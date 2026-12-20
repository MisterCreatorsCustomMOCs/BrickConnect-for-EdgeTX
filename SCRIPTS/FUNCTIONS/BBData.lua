-- BBData v1.2 - data for the phone display of the MC Brick Bridge
-- (c) MisterCreators Custom MOCs - mistercreator.de
--
-- Lua function script. Sends model name, timers, transmitter battery and
-- the telemetry sensors of the model to the MC Brick Bridge (2.6 or newer),
-- which shows them on the phone page (Handy-Display).
--
-- Setup (once, works for all models):
--   Radio settings -> Global Functions -> new function:
--   switch "ON", function "Lua Script", value "BBData"
--
-- Frames: CRSF 0x8C [0xEE][0xEA][cmd][...], no answers from the bridge
--   0x40 VALUES  n x (key, int32 LE value x100)  key 1 tx battery, 2..4 timers, 32+i sensor i
--   0x41 NAME    model name\0, sensor count
--   0x42 SENSOR  i, prec, unit\0, name\0
--   0x43 TIMER   i, name\0
--   0x44 LPCFG   stream, mask lo, mask hi        LightPad (1.7+) buttons shown (bit 0 = button 1, bit 8 = hazards)
--   0x45 LPNAME  stream, button, name\0 (UTF-8)
--   0x47 LPSTATE n x (stream, states hi, states lo, hazards)   2 bits per button, button 1 highest
-- From the bridge: 0xC6 LPTAP stream, button, seq -> shm var 16 (seq*256 + stream*16 + button),
--   the LightPad widget of that stream handles it like a tap on the screen.
-- Nothing is sent while a tool (e.g. Brick Connect) is open: EdgeTX pauses
-- function scripts then.

local FRAME, ADDR_MODULE, ADDR_RADIO = 0x8C, 0xEE, 0xEA
local MAX_SENSORS = 24
local VALUE_EVERY = 25       -- 10 ms ticks: values 4 x per second
local META_EVERY  = 500      -- names / sensor list again every 5 s

local UNITS = { [1] = "V", [2] = "A", [3] = "mA", [4] = "kts", [5] = "m/s", [6] = "ft/s",
  [7] = "km/h", [8] = "mph", [9] = "m", [10] = "ft", [11] = "C", [12] = "F", [13] = "%",
  [14] = "mAh", [15] = "W", [16] = "mW", [17] = "dB", [18] = "rpm", [19] = "g", [20] = "deg",
  [21] = "rad", [22] = "ml", [23] = "fOz", [24] = "ml/m", [25] = "Hz", [26] = "ms",
  [27] = "us", [28] = "km", [29] = "dBm" }

local queue = {}
local lightpads = {}         -- [stream] = { mask, names = { [i] = name } }
local lpSent = {}            -- [stream] = last sent state value
local tapSeq = 0
local sensors = {}           -- { name, prec, unit }
local timers = {}            -- { idx, name }
local modelName = nil
local lastValues, lastMeta = 0, -10000
local metaAgain = false     -- after a model change: send the names a 2nd time

local function push(cmd, args)
  local d = { ADDR_MODULE, ADDR_RADIO, cmd }
  for i = 1, #args do d[#d + 1] = args[i] end
  queue[#queue + 1] = d
end

local function addStr(t, s, utf8)
  s = s or ""
  for i = 1, #s do
    local b = string.byte(s, i)
    if (b >= 0x20 and b < 0x7F) or (utf8 and b >= 0x80) then t[#t + 1] = b end   -- ASCII (or UTF-8)
  end
  t[#t + 1] = 0
end

-- LightPad widgets (1.7+) write their buttons to /WIDGETS/<name>/remote.txt
local LP_NAMES = { "LightPad", "LightPad2", "LightPad3", "LightPad4", "LightPad5", "LightPad6" }

local function readLightPads()
  lightpads = {}
  local info = model.getInfo()
  local current = info and info.name or ""
  local folders = {}
  local ok = pcall(function()
    for n in dir("/WIDGETS") do
      if string.sub(n, 1, 8) == "LightPad" then folders[#folders + 1] = n end
    end
  end)
  if not ok or #folders == 0 then folders = LP_NAMES end
  for _, n in ipairs(folders) do
    local f = io.open("/WIDGETS/" .. n .. "/remote.txt", "r")
    if f then
      local txt = io.read(f, 1024) or ""
      io.close(f)
      local lp = { mask = 0, names = {} }
      local mdl, stream
      for line in string.gmatch(txt, "[^\n]+") do
        local k, v = string.match(line, "^([^=]+)=(.*)$")
        if k == "model" then mdl = v
        elseif k == "stream" then stream = tonumber(v)
        elseif k and tonumber(k) then
          local i = tonumber(k)
          if i >= 1 and i <= 9 then
            lp.names[i] = string.sub(v, 1, 20)
            lp.mask = bit32.bor(lp.mask, bit32.lshift(1, i - 1))
          end
        end
      end
      if mdl == current and stream and stream >= 1 and stream <= 6 and lp.mask > 0 then
        lightpads[stream] = lp
      end
    end
  end
  lpSent = {}
end

local function lpState(stream)
  local v1 = getShmVar and getShmVar(2 * stream - 1) or 0
  local v2 = getShmVar and getShmVar(2 * stream) or 0
  local hz = bit32.band(v1, 0x40000000) ~= 0 and 1 or 0
  return bit32.band(v1, 0xFF), bit32.band(v2, 0xFF), hz
end

local function sendLightPadStates(onlyChanged)
  local a = {}
  for s, _ in pairs(lightpads) do
    local hi, lo, hz = lpState(s)
    local key = hi * 512 + lo * 2 + hz
    if not onlyChanged or lpSent[s] ~= key then
      a[#a + 1] = s
      a[#a + 1] = hi
      a[#a + 1] = lo
      a[#a + 1] = hz
      lpSent[s] = key
    end
  end
  if #a > 0 then
    local d = { ADDR_MODULE, ADDR_RADIO, 0x47 }
    for i = 1, #a do d[#d + 1] = a[i] end
    table.insert(queue, 1, d)      -- before the other frames: fast feedback on the phone
  end
end

-- taps from the phone
local function readTaps()
  for _ = 1, 4 do
    local cmd, d = crossfireTelemetryPop()
    if not cmd then return end
    if cmd == FRAME and d and d[1] == ADDR_RADIO and d[3] == 0xC6 and d[4] and d[5] and setShmVar then
      tapSeq = (tapSeq + 1) % 256
      setShmVar(16, tapSeq * 256 + d[4] * 16 + d[5])
    end
  end
end

local function addInt32(t, v)
  v = math.floor(v + 0.5)
  if v < 0 then v = v + 4294967296 end
  for _ = 1, 4 do
    t[#t + 1] = v % 256
    v = math.floor(v / 256)
  end
end

-- read the sensor and timer setup of the model
local function readSetup()
  sensors = {}
  for i = 0, 59 do
    local s = model.getSensor(i)
    if s and s.name and s.name ~= "" then
      sensors[#sensors + 1] = { name = s.name, prec = s.prec or 0, unit = UNITS[s.unit or 0] or "" }
      if #sensors >= MAX_SENSORS then break end
    end
  end
  timers = {}
  for i = 0, 2 do
    local t = model.getTimer(i)
    if t and t.mode and t.mode ~= 0 then
      timers[#timers + 1] = { idx = i, name = (t.name and t.name ~= "") and t.name or ("Timer " .. (i + 1)) }
    end
  end
end

local function sendMeta()
  local a = {}
  local info = model.getInfo()
  addStr(a, info and info.name or "")
  a[#a + 1] = #sensors
  push(0x41, a)
  for i = 1, #sensors do
    local s = sensors[i]
    local b = { i - 1, s.prec }
    addStr(b, s.unit)
    addStr(b, s.name)
    push(0x42, b)
  end
  for i = 1, #timers do
    local b = { timers[i].idx }
    addStr(b, timers[i].name)
    push(0x43, b)
  end
  for s, lp in pairs(lightpads) do
    push(0x44, { s, lp.mask % 256, math.floor(lp.mask / 256) })
    for i = 1, 9 do
      if lp.names[i] then
        local b = { s, i }
        addStr(b, lp.names[i], true)
        push(0x45, b)
      end
    end
  end
end

local function sendValues()
  local items = {}
  local tx = getValue("tx-voltage")
  if type(tx) == "number" then items[#items + 1] = { 1, tx * 100 } end
  for i = 1, #timers do
    local t = model.getTimer(timers[i].idx)
    if t and t.value then items[#items + 1] = { 2 + timers[i].idx, t.value * 100 } end
  end
  for i = 1, #sensors do
    -- only current values: a sensor of a receiver that is switched off sends nothing,
    -- so the phone shows "-" and the status tile "receiver lost"
    local v
    if getSourceValue then
      local val, current = getSourceValue(sensors[i].name)
      if current then v = val end
    else
      v = getValue(sensors[i].name)
    end
    if type(v) == "number" then items[#items + 1] = { 31 + i, v * 100 } end
  end
  -- max 11 values per frame
  local a = {}
  for i = 1, #items do
    a[#a + 1] = items[i][1]
    addInt32(a, items[i][2])
    if #a >= 55 then
      push(0x40, a)
      a = {}
    end
  end
  if #a > 0 then push(0x40, a) end
  sendLightPadStates(false)
end

local function run()
  local t = getTime()
  local info = model.getInfo()
  local name = info and ((info.name or "") .. "|" .. (info.filename or "")) or ""
  if name ~= modelName then
    modelName = name
    readSetup()
    queue = {}
    lastMeta = -10000
    metaAgain = true
  end
  if #queue == 0 then
    if t - lastMeta >= META_EVERY then
      readSetup()
      readLightPads()
      sendMeta()
      lastMeta = t
      if metaAgain then
        -- the bridge may learn the new receiver number only after our first names
        lastMeta = t - META_EVERY + 150
        metaAgain = false
      end
    elseif t - lastValues >= VALUE_EVERY then
      sendValues()
      lastValues = t
    end
  end
  readTaps()
  sendLightPadStates(true)
  -- one frame per call
  if #queue > 0 then
    local avail = crossfireTelemetryPush()
    if avail then
      crossfireTelemetryPush(FRAME, table.remove(queue, 1))
    elseif avail == nil then
      queue = {}         -- no CRSF module active
    end
  end
end

return { run = run }
