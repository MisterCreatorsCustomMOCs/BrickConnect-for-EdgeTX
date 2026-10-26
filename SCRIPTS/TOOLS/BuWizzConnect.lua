-- BuWizz Connect v1.1 for EdgeTX (Flysky Paladin PL18 / PL18EV)
-- Pairs, names and assigns BuWizz 2.0 / 3.0 per model through the
-- MC BuWizz Bridge (internal CRSF module on the Bluetooth port).
--
-- Every model (receiver number) has its own list of up to 4 BuWizz.
-- Channels are assigned in list order: BuWizz 3.0 = 6, BuWizz 2.0 = 4.
--
-- by MisterCreators Custom MOCs - mistercreator.de
--
-- Install: /SCRIPTS/TOOLS/BuWizzConnect.lua
local toolName = "TNS|BuWizz Connect|TNE"

local APP_NAME = "BuWizz Connect"
local VERSION  = "v1.1"
local AUTHOR   = "MisterCreators Custom MOCs"

---------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------
local CFG = {
  cfgFile  = "/SCRIPTS/TOOLS/BuWizzConnect.cfg",
  scanTime = 5,                 -- seconds
}

local FRAME       = 0x8C        -- CRSF frame type of the bridge
local ADDR_MODULE = 0xEE
local ADDR_RADIO  = 0xEA
local LIB_MAX     = 16

---------------------------------------------------------------------
-- Texts
---------------------------------------------------------------------
local TXT = {
  de = {
    receiver = "Empfänger-Nr. %d",
    noRf1 = "Internes HF ist in diesem Modell nicht aktiv.",
    noRf2 = "Modell > Internes HF > CRSF einschalten.",
    noBridge1 = "Keine Antwort von der MC BuWizz Bridge.",
    noBridge2 = "Ist die Bridge angeschlossen und eingeschaltet?",
    empty1 = "Diesem Modell ist noch kein BuWizz zugeordnet.",
    empty2 = "Tippe unten auf  + BuWizz.",
    empty3 = "Jedes Modell braucht eine eigene Empfänger-Nr.",
    empty4 = "(Modell > Internes HF > Empfänger)",
    connected = "verbunden", connecting = "verbindet ...", off = "getrennt", err = "Fehler!",
    add = "+ BuWizz", all = "Alle BuWizz",
    scanTitle = "BuWizz suchen", scanning = "Suche läuft", scanHint = "ca. %d Sekunden",
    scanTip = "BuWizz einschalten, die App darf nicht verbunden sein.",
    noneFound1 = "Kein BuWizz gefunden.",
    noneFound2 = "Eingeschaltet? Nicht mit der App verbunden?",
    again = "Erneut suchen",
    known = "bekannt", new = "neu", inModel = "in diesem Modell",
    libTitle = "Alle BuWizz", libEmpty = "Noch keine BuWizz bekannt.", searchNew = "+ Neuen BuWizz suchen",
    power = "Leistung", stop = "Stopp", brake = "Bremsen", coast = "Auslaufen",
    rename = "Umbenennen", addModel = "Zu Modell hinzufügen", remModel = "Aus Modell entfernen",
    connect = "Verbinden", disconnect = "Trennen", identify = "Blinken (3.0)",
    up = "Nach vorne", down = "Nach hinten", forget = "Vergessen",
    notInModel = "nicht in diesem Modell", slot = "Platz %d",
    orderHint = "Reihenfolge = Kanäle: BuWizz 3.0 belegt 6, BuWizz 2.0 belegt 4",
    gone = "Gerät nicht mehr vorhanden.",
    forgetTitle = "Vergessen?", forgetQ = '"%s" wirklich vergessen?',
    forgetHint = "Der BuWizz wird aus allen Modellen entfernt.", cancel = "Abbrechen",
    nameTitle = "Name eingeben", nameHint = "max. 16 Zeichen", space = "Leer", ok = "OK",
    nameEmpty = "Der Name darf nicht leer sein",
    blinking = "Die LEDs des BuWizz blinken",
    added = "Zum Modell hinzugefügt", failed = "Aktion nicht möglich",
    rc1 = "Modell ist voll (max. 4 BuWizz)", rc2 = "Nicht genug Kanäle frei (max. 16)",
    rc3 = "Geräteliste ist voll (max. 16)", rc4 = "Ungültige Auswahl",
  },
  en = {
    receiver = "Receiver %d",
    noRf1 = "The internal RF module is off in this model.",
    noRf2 = "Model > Internal RF > CRSF.",
    noBridge1 = "No answer from the MC BuWizz Bridge.",
    noBridge2 = "Is the bridge connected and powered?",
    empty1 = "No BuWizz is assigned to this model yet.",
    empty2 = "Tap  + BuWizz  below.",
    empty3 = "Every model needs its own receiver number.",
    empty4 = "(Model > Internal RF > Receiver)",
    connected = "connected", connecting = "connecting ...", off = "disconnected", err = "Error!",
    add = "+ BuWizz", all = "All BuWizz",
    scanTitle = "Search BuWizz", scanning = "Searching", scanHint = "about %d seconds",
    scanTip = "Switch the BuWizz on. The app must not be connected.",
    noneFound1 = "No BuWizz found.",
    noneFound2 = "Switched on? Not connected to the app?",
    again = "Search again",
    known = "known", new = "new", inModel = "in this model",
    libTitle = "All BuWizz", libEmpty = "No BuWizz known yet.", searchNew = "+ Search new BuWizz",
    power = "Power", stop = "Stop", brake = "Brake", coast = "Coast",
    rename = "Rename", addModel = "Add to model", remModel = "Remove from model",
    connect = "Connect", disconnect = "Disconnect", identify = "Blink (3.0)",
    up = "Move up", down = "Move down", forget = "Forget",
    notInModel = "not in this model", slot = "Slot %d",
    orderHint = "Order = channels: BuWizz 3.0 uses 6, BuWizz 2.0 uses 4",
    gone = "Device no longer exists.",
    forgetTitle = "Forget?", forgetQ = 'Really forget "%s"?',
    forgetHint = "The BuWizz is removed from all models.", cancel = "Cancel",
    nameTitle = "Enter name", nameHint = "max. 16 characters", space = "Space", ok = "OK",
    nameEmpty = "The name must not be empty",
    blinking = "The LEDs of the BuWizz are blinking",
    added = "Added to the model", failed = "Not possible",
    rc1 = "Model is full (max. 4 BuWizz)", rc2 = "Not enough free channels (max. 16)",
    rc3 = "Device list is full (max. 16)", rc4 = "Invalid selection",
  },
}

local POWER = { [0] = "Slow", "Normal", "Fast", "Ludicrous" }

---------------------------------------------------------------------
-- State
---------------------------------------------------------------------
local W, H
local C = {}
local lang = "en"
local screen = "main"     -- main | scan | lib | detail | kbd | confirm
local buttons = {}
local exitReq = false
local toast, toastUntil = nil, 0
local page = 0

local bridge = { ok = false, model = 0, scanState = 0, scanCount = 0, ver = -1,
                 slots = {}, lastRx = 0 }
local lib = {}            -- [0..15]
local libVer = -2
local scan = {}
local scanPhase = "idle"  -- idle | req | run | done
local queue = {}
local lastStatus = 0
local detailIdx
local kbd = { text = "", shift = true }

local function T(k) return TXT[lang][k] or k end

---------------------------------------------------------------------
-- Helpers (same look as RC Box PortFinder)
---------------------------------------------------------------------
local function F(v) return math.floor(v + 0.5) end

local function rect(x, y, w, h, c)
  lcd.drawFilledRectangle(F(x), F(y), F(w), F(h), c)
end
local function text(x, y, s, fl)
  lcd.drawText(F(x), F(y), s, fl or 0)
end

local function toastMsg(s)
  toast = s
  toastUntil = getTime() + 250
end

local function addBtn(x, y, w, h, fn)
  buttons[#buttons + 1] = { x = x, y = y, w = w, h = h, fn = fn }
end

local function button(x, y, w, h, label, fn, style, small)
  local bg, fg = C.btn, C.white
  if style == "primary" then bg, fg = C.accent, C.black
  elseif style == "on" then bg, fg = C.on, C.black
  elseif style == "danger" then bg, fg = C.danger, C.white
  elseif style == "off" then bg, fg = C.btnOff, C.text end
  rect(x, y, w, h, bg)
  local fsz = small and SMLSIZE or 0
  local th = small and 7 or 9
  text(x + w / 2, y + h / 2 - th, label, CENTER + fsz + fg)
  if fn and style ~= "off" then addBtn(x, y, w, h, fn) end
end

local function s8(b)
  if b and b > 127 then return b - 256 end
  return b or 0
end

local function readString(d, from)
  local t = {}
  for i = from, #d do
    if d[i] == 0 then break end
    t[#t + 1] = string.char(d[i])
  end
  return table.concat(t)
end

local function modelTxt(m)
  if m == 3 then return "3.0" elseif m == 2 then return "2.0" end
  return "?"
end

local function devName(idx)
  local e = idx and lib[idx]
  if e and e.used then return e.name end
  return "BuWizz"
end

---------------------------------------------------------------------
-- Config (language)
---------------------------------------------------------------------
local function loadCfg()
  local hasLang = false
  local f = io.open(CFG.cfgFile, "r")
  if f then
    local s = io.read(f, 64) or ""
    io.close(f)
    if string.find(s, "lang=de", 1, true) then lang = "de"; hasLang = true
    elseif string.find(s, "lang=en", 1, true) then lang = "en"; hasLang = true end
  end
  if not hasLang and getGeneralSettings then
    local ok, gs = pcall(getGeneralSettings)
    if ok and gs and type(gs.language) == "string" and
       string.lower(string.sub(gs.language, 1, 2)) == "de" then
      lang = "de"
    end
  end
end

local function saveCfg()
  local f = io.open(CFG.cfgFile, "w")
  if f then
    io.write(f, "lang=" .. lang)
    io.close(f)
  end
end

---------------------------------------------------------------------
-- Bridge communication
---------------------------------------------------------------------
local function send(cmd, args)
  local data = { ADDR_MODULE, ADDR_RADIO, cmd }
  if args then
    for i = 1, #args do data[#data + 1] = args[i] end
  end
  queue[#queue + 1] = data
end

local function queueHas(cmd)
  for i = 1, #queue do
    if queue[i][3] == cmd then return true end
  end
  return false
end

local RC = { [-1] = "rc1", [-2] = "rc2", [-3] = "rc3", [-4] = "rc4" }

local function handleFrame(d)
  if d[1] ~= ADDR_RADIO or d[2] ~= ADDR_MODULE then return end
  local cmd = d[3] - 0x80
  bridge.ok = true
  bridge.lastRx = getTime()

  if cmd == 0x01 then
    bridge.model = d[4] or 0
    bridge.scanState = d[5] or 0
    bridge.scanCount = d[6] or 0
    bridge.ver = (d[8] or 0) + (d[9] or 0) * 256
    local n = d[10] or 0
    local slots = {}
    for s = 1, n do
      local o = 10 + (s - 1) * 10
      local flags = d[o + 8] or 0
      slots[s] = {
        lib = d[o + 1], link = d[o + 2], model = d[o + 3],
        volt = ((d[o + 4] or 0) + (d[o + 5] or 0) * 256) / 100,
        amp = (d[o + 6] or 0) / 10,
        rssi = s8(d[o + 7]),
        err = (flags % 2) == 1,
        first = (d[o + 9] or 0) + 1,
        count = d[o + 10] or 0,
      }
    end
    bridge.slots = slots
    if bridge.ver ~= libVer then
      libVer = bridge.ver
      for i = 0, LIB_MAX - 1 do send(0x02, { i }) end
    end
    if scanPhase == "req" and bridge.scanState == 1 then scanPhase = "run" end
    if scanPhase == "run" and bridge.scanState == 2 then
      scanPhase = "done"
      scan = {}
      for i = 0, bridge.scanCount - 1 do send(0x04, { i }) end
    end

  elseif cmd == 0x02 then
    local idx = d[4]
    lib[idx] = {
      idx = idx, used = d[5] == 1, model = d[6], power = d[7], stop = d[8],
      slot = (d[9] ~= 0xFF) and d[9] or nil, disabled = d[10] == 1,
      name = readString(d, 17),
    }

  elseif cmd == 0x04 then
    local i = d[4]
    scan[i + 1] = {
      i = i, model = d[6], rssi = s8(d[7]),
      lib = (d[8] ~= 0xFF) and d[8] or nil,
      name = readString(d, 15),
    }

  elseif cmd == 0x05 then
    local rc = s8(d[4])
    if rc >= 0 then toastMsg(T("added")) else toastMsg(T(RC[rc] or "failed")) end
    libVer = -2

  elseif cmd == 0x08 then
    local rc = s8(d[4])
    if rc < 0 then toastMsg(T(RC[rc] or "failed")) end

  elseif cmd >= 0x06 and cmd <= 0x0C then
    if s8(d[4]) < 0 then toastMsg(T("failed")) end
  end
end

local function comm()
  for _ = 1, 20 do
    local cmd, data = crossfireTelemetryPop()
    if cmd == nil then break end
    if cmd == FRAME and data then handleFrame(data) end
  end

  local t = getTime()
  if bridge.ok and t - bridge.lastRx > 300 then bridge.ok = false end

  if t - lastStatus > 40 and not queueHas(0x01) and #queue < 4 then
    send(0x01)
    lastStatus = t
  end

  if #queue > 0 then
    local avail = crossfireTelemetryPush()
    if avail then
      crossfireTelemetryPush(FRAME, table.remove(queue, 1))
    elseif avail == nil then
      queue = {}   -- no CRSF module active
    end
  end
end

local function crsfActive()
  return crossfireTelemetryPush() ~= nil
end

---------------------------------------------------------------------
-- Shared UI parts
---------------------------------------------------------------------
local function closeButton()
  local bw = 48
  local x = W - bw
  rect(x, 0, bw, 38, C.danger)
  local cx, cy, s = x + bw / 2, 19, 8
  for o = -1, 1 do
    lcd.drawLine(F(cx - s + o), F(cy - s), F(cx + s + o), F(cy + s), SOLID, C.white)
    lcd.drawLine(F(cx - s + o), F(cy + s), F(cx + s + o), F(cy - s), SOLID, C.white)
  end
  addBtn(x, 0, bw, 38, function() exitReq = true end)
end

local function titleBar(title, backFn)
  rect(0, 0, W, 38, C.bar)
  local tx = 12
  if backFn then
    button(0, 0, 44, 38, "<", backFn)
    tx = 54
  end
  if title then text(tx, 9, title, C.white) end
  closeButton()
end

local function drawToast(y)
  if toast and getTime() < toastUntil then
    rect(W / 2 - 180, y, 360, 26, C.toast)
    text(W / 2, y + 5, toast, CENTER + C.black)
  end
end

local function bottomBar()
  local by = H - 54
  rect(0, by, W, 54, C.bar)
  return by
end

local function rssiBars(x, y, rssi)
  local q = 0
  if rssi ~= 0 then
    if rssi > -60 then q = 4 elseif rssi > -70 then q = 3 elseif rssi > -80 then q = 2 else q = 1 end
  end
  for i = 1, 4 do
    local bh = 3 + i * 3
    rect(x + (i - 1) * 5, y + 15 - bh, 3, bh, i <= q and C.white or C.btn)
  end
end

local function pager(total, perPage, y)
  local pages = math.max(1, math.ceil(total / perPage))
  if page >= pages then page = pages - 1 end
  if pages <= 1 then return end
  button(W / 2 - 110, y, 60, 26, "<", function() page = (page - 1) % pages end, nil, true)
  text(W / 2, y + 6, (page + 1) .. " / " .. pages, CENTER + SMLSIZE + C.text)
  button(W / 2 + 50, y, 60, 26, ">", function() page = (page + 1) % pages end, nil, true)
end

local function drawNoBridge(y)
  if not crsfActive() then
    text(W / 2, y, T("noRf1"), CENTER + C.white)
    text(W / 2, y + 26, T("noRf2"), CENTER + SMLSIZE + C.text)
  else
    text(W / 2, y, T("noBridge1"), CENTER + C.white)
    text(W / 2, y + 26, T("noBridge2"), CENTER + SMLSIZE + C.text)
  end
end

local function linkInfo(sl)
  if sl.err then return C.danger, T("err") end
  if sl.link == 2 then return C.ok, T("connected") end
  if sl.link == 1 then return C.accent, T("connecting") end
  return C.text, T("off")
end

---------------------------------------------------------------------
-- Screens
---------------------------------------------------------------------
local function openDetail(idx)
  detailIdx = idx
  screen = "detail"
end

local function startScan()
  scan = {}
  scanPhase = "req"
  send(0x03, { CFG.scanTime })
  screen = "scan"
  page = 0
end

local function drawMain()
  titleBar(nil)
  text(12, 2, APP_NAME, C.white)
  text(12, 21, VERSION .. "  ·  " .. string.format(T("receiver"), bridge.model), SMLSIZE + C.text)

  -- language switch (as in RC Box PortFinder)
  button(176, 6, 46, 26, string.upper(lang), function()
    lang = (lang == "de") and "en" or "de"
    saveCfg()
  end, nil, true)

  local by = bottomBar()
  if not bridge.ok then
    drawNoBridge(110)
  else
    local slots = bridge.slots
    if #slots == 0 then
      text(W / 2, 80, T("empty1"), CENTER + C.white)
      text(W / 2, 106, T("empty2"), CENTER + SMLSIZE + C.text)
      text(W / 2, 150, T("empty3"), CENTER + SMLSIZE + C.text)
      text(W / 2, 168, T("empty4"), CENTER + SMLSIZE + C.text)
    end
    local y = 44
    for s = 1, #slots do
      local sl = slots[s]
      local ch = 52
      local col, state = linkInfo(sl)
      rect(6, y, W - 12, ch - 4, C.bar)
      rect(6, y, 5, ch - 4, col)
      text(20, y + 4, devName(sl.lib), C.white)
      local info = "BuWizz " .. modelTxt(sl.model) .. "  ·  CH" .. sl.first .. "-" .. (sl.first + sl.count - 1)
      if sl.link == 2 then
        info = info .. "  ·  " .. string.format("%.2f V", sl.volt) .. "  ·  " .. string.format("%.1f A", sl.amp)
      end
      text(20, y + 26, info, SMLSIZE + C.text)
      text(W - 46, y + 6, state, RIGHT + SMLSIZE + col)
      if sl.link == 2 then rssiBars(W - 38, y + 4, sl.rssi) end
      local libIdx = sl.lib
      addBtn(6, y, W - 12, ch - 4, function() openDetail(libIdx) end)
      y = y + ch
    end
  end

  local bw = (W - 18) / 2
  button(6, by + 7, bw, 40, T("add"), startScan,
         (bridge.ok and #bridge.slots < 4) and "primary" or "off")
  button(12 + bw, by + 7, bw, 40, T("all"), function()
    screen = "lib"
    page = 0
  end, bridge.ok and "normal" or "off")
  drawToast(by - 30)
end

local function drawScan()
  titleBar(T("scanTitle"), function() screen = "main" end)
  local by = bottomBar()
  if not bridge.ok then
    drawNoBridge(110)
    return
  end

  if scanPhase == "req" or scanPhase == "run" then
    local dots = string.rep(".", math.floor(getTime() / 50) % 4)
    text(W / 2, 100, T("scanning") .. dots, CENTER + MIDSIZE + C.white)
    text(W / 2, 136, string.format(T("scanHint"), CFG.scanTime), CENTER + SMLSIZE + C.text)
    text(W / 2, by + 18, T("scanTip"), CENTER + SMLSIZE + C.text)
    return
  end

  local per = 4
  if #scan == 0 then
    text(W / 2, 100, T("noneFound1"), CENTER + C.white)
    text(W / 2, 126, T("noneFound2"), CENTER + SMLSIZE + C.text)
  end
  local y = 44
  for k = page * per + 1, math.min(#scan, page * per + per) do
    local e = scan[k]
    if e then
      rect(6, y, W - 12, 42, C.bar)
      local nm = e.lib and devName(e.lib) or ((e.name ~= "" and e.name) or "BuWizz")
      text(16, y + 3, nm, C.white)
      local tag
      if e.lib then
        local le = lib[e.lib]
        tag = (le and le.slot) and T("inModel") or T("known")
      else
        tag = T("new")
      end
      text(16, y + 23, "BuWizz " .. modelTxt(e.model) .. "  ·  " .. e.rssi .. " dBm  ·  " .. tag,
           SMLSIZE + C.text)
      rssiBars(W - 90, y + 12, e.rssi)
      button(W - 60, y + 5, 48, 32, "+", nil, "primary")
      local si = e.i
      addBtn(6, y, W - 12, 42, function()
        send(0x05, { si })
        screen = "main"
      end)
      y = y + 46
    end
  end
  pager(#scan, per, by - 32)
  button(6, by + 7, W - 12, 40, T("again"), startScan, "primary")
end

local function drawLib()
  titleBar(T("libTitle"), function() screen = "main"; page = 0 end)
  local by = bottomBar()
  if not bridge.ok then
    drawNoBridge(110)
    return
  end

  local list = {}
  for i = 0, LIB_MAX - 1 do
    if lib[i] and lib[i].used then list[#list + 1] = lib[i] end
  end
  local per = 4
  if #list == 0 then text(W / 2, 100, T("libEmpty"), CENTER + C.white) end
  local y = 44
  for k = page * per + 1, math.min(#list, page * per + per) do
    local e = list[k]
    rect(6, y, W - 12, 42, C.bar)
    if e.slot then rect(6, y, 5, 42, C.accent) end
    text(16, y + 3, e.name, C.white)
    text(16, y + 23, "BuWizz " .. modelTxt(e.model) .. "  ·  " .. T("power") .. " " .. (POWER[e.power] or "?"),
         SMLSIZE + C.text)
    if e.slot then text(W - 16, y + 12, T("inModel"), RIGHT + SMLSIZE + C.accent) end
    local idx = e.idx
    addBtn(6, y, W - 12, 42, function() openDetail(idx) end)
    y = y + 46
  end
  pager(#list, per, by - 32)
  button(6, by + 7, W - 12, 40, T("searchNew"), startScan, "primary")
end

local function slotOf(idx)
  for s = 1, #bridge.slots do
    if bridge.slots[s].lib == idx then return s, bridge.slots[s] end
  end
  return nil
end

local function drawDetail()
  local e = lib[detailIdx]
  titleBar(e and e.used and (e.name .. "  ·  BuWizz " .. modelTxt(e.model)) or "BuWizz",
           function() screen = "main" end)
  if not e or not e.used then
    text(W / 2, 110, T("gone"), CENTER + C.white)
    return
  end
  local idx = e.idx
  local s, sl = slotOf(idx)

  -- status line
  rect(0, 38, W, 26, C.bg)
  local st = T("notInModel")
  local col = C.text
  if sl then
    local c2, state = linkInfo(sl)
    col = c2
    st = string.format(T("slot"), s) .. "  ·  CH" .. sl.first .. "-" .. (sl.first + sl.count - 1) .. "  ·  " .. state
    if sl.link == 2 then st = st .. "  ·  " .. string.format("%.2f V", sl.volt) end
  end
  text(12, 44, st, SMLSIZE + col)

  local bw, bh, gap = (W - 18) / 2, 40, 6
  local x1, x2 = 6, 12 + bw
  local y = 66

  button(x1, y, bw, bh, T("rename"), function()
    kbd.text = e.name
    kbd.shift = false
    screen = "kbd"
  end)
  if sl then
    button(x2, y, bw, bh, T("remModel"), function() send(0x08, { idx, 0 }) end)
  else
    button(x2, y, bw, bh, T("addModel"), function() send(0x08, { idx, 1 }) end, "primary")
  end
  y = y + bh + gap

  if sl and sl.link == 0 then
    button(x1, y, bw, bh, T("connect"), function() send(0x09, { idx, 1 }) end, "primary")
  else
    button(x1, y, bw, bh, T("disconnect"), function() send(0x09, { idx, 0 }) end,
           sl and "normal" or "off")
  end
  button(x2, y, bw, bh, T("identify"), function()
    send(0x0C, { idx })
    toastMsg(T("blinking"))
  end, (sl and sl.link == 2 and e.model == 3) and "normal" or "off")
  y = y + bh + gap

  button(x1, y, bw, bh, T("power") .. ": " .. (POWER[e.power] or "?"), function()
    e.power = (e.power + 1) % 4
    send(0x0A, { idx, e.power, e.stop })
  end)
  button(x2, y, bw, bh, T("stop") .. ": " .. (e.stop == 1 and T("brake") or T("coast")), function()
    e.stop = 1 - e.stop
    send(0x0A, { idx, e.power, e.stop })
  end, e.stop == 1 and "on" or nil)
  y = y + bh + gap

  local hw = (bw - gap) / 2
  button(x1, y, hw, bh, T("up"), function() send(0x0B, { idx, 0 }) end,
         (s and s > 1) and "normal" or "off", true)
  button(x1 + hw + gap, y, hw, bh, T("down"), function() send(0x0B, { idx, 1 }) end,
         (s and s < #bridge.slots) and "normal" or "off", true)
  button(x2, y, bw, bh, T("forget"), function() screen = "confirm" end, "danger")

  local by = bottomBar()
  text(W / 2, by + 18, T("orderHint"), CENTER + SMLSIZE + C.text)
  drawToast(by - 30)
end

local function drawConfirm()
  local e = lib[detailIdx]
  titleBar(T("forgetTitle"), function() screen = "detail" end)
  local nm = e and e.name or "BuWizz"
  text(W / 2, 90, string.format(T("forgetQ"), nm), CENTER + C.white)
  text(W / 2, 118, T("forgetHint"), CENTER + SMLSIZE + C.text)
  local bw = (W - 18) / 2
  button(6, 170, bw, 46, T("cancel"), function() screen = "detail" end)
  button(12 + bw, 170, bw, 46, T("forget"), function()
    send(0x07, { detailIdx })
    screen = "lib"
    page = 0
  end, "danger")
end

-- on-screen keyboard
local KEYS = {
  "1234567890",
  "QWERTZUIOP",
  "ASDFGHJKL-",
  "YXCVBNM_.#",
}

local function drawKbd()
  titleBar(T("nameTitle"), function() screen = "detail" end)
  rect(6, 44, W - 12, 34, C.bar)
  local cursor = (math.floor(getTime() / 50) % 2 == 0) and "_" or " "
  text(16, 52, kbd.text .. cursor, C.white)
  text(W - 16, 54, T("nameHint"), RIGHT + SMLSIZE + C.text)

  local gap = 4
  local kw, kh = (W - 12 - 9 * gap) / 10, 40
  local y = 84
  for r = 1, #KEYS do
    local row = KEYS[r]
    for c = 1, #row do
      local ch = string.sub(row, c, c)
      if not kbd.shift then ch = string.lower(ch) end
      local key = ch
      button(6 + (c - 1) * (kw + gap), y, kw, kh, ch, function()
        if #kbd.text < 16 then kbd.text = kbd.text .. key end
      end)
    end
    y = y + kh + gap
  end
  local bw = (W - 12 - 3 * gap) / 4
  button(6, y, bw, kh, kbd.shift and "ABC" or "abc", function() kbd.shift = not kbd.shift end,
         kbd.shift and "on" or nil)
  button(6 + (bw + gap), y, bw, kh, T("space"), function()
    if #kbd.text < 16 then kbd.text = kbd.text .. " " end
  end)
  button(6 + 2 * (bw + gap), y, bw, kh, "<-", function()
    kbd.text = string.sub(kbd.text, 1, -2)
  end)
  button(6 + 3 * (bw + gap), y, bw, kh, T("ok"), function()
    -- EdgeTX Lua has no string methods (s:gsub), so string.gsub is used
    local name = string.gsub(kbd.text, "^%s+", "")
    name = string.gsub(name, "%s+$", "")
    if #name == 0 then
      toastMsg(T("nameEmpty"))
      return
    end
    local args = { detailIdx }
    for i = 1, #name do args[#args + 1] = string.byte(name, i) end
    send(0x06, args)
    if lib[detailIdx] then lib[detailIdx].name = name end
    screen = "detail"
  end, "primary")
  drawToast(48)
end

---------------------------------------------------------------------
-- Tool functions
---------------------------------------------------------------------
local function init()
  W, H = LCD_W, LCD_H
  -- same palette as RC Box PortFinder
  C.bg      = lcd.RGB(22, 24, 28)
  C.bar     = lcd.RGB(40, 44, 52)
  C.btn     = lcd.RGB(62, 68, 80)
  C.btnOff  = lcd.RGB(48, 52, 60)
  C.text    = lcd.RGB(170, 176, 188)
  C.white   = lcd.RGB(255, 255, 255)
  C.black   = lcd.RGB(0, 0, 0)
  C.accent  = lcd.RGB(255, 196, 0)
  C.on      = lcd.RGB(120, 210, 255)
  C.danger  = lcd.RGB(200, 50, 50)
  C.toast   = lcd.RGB(255, 220, 120)
  C.ok      = lcd.RGB(90, 200, 120)
  loadCfg()
  send(0x01)
end

local function run(event, touchState)
  if event == EVT_VIRTUAL_EXIT then
    if screen == "main" then exitReq = true
    elseif screen == "kbd" or screen == "confirm" then screen = "detail"
    else screen = "main" end
  end

  if event == EVT_TOUCH_TAP and touchState then
    local tx, ty = touchState.x, touchState.y
    for i = #buttons, 1, -1 do
      local b = buttons[i]
      if tx >= b.x and tx <= b.x + b.w and ty >= b.y and ty <= b.y + b.h then
        b.fn()
        break
      end
    end
  end

  if exitReq then return 1 end

  comm()

  buttons = {}
  lcd.clear(C.bg)
  if screen == "main" then drawMain()
  elseif screen == "scan" then drawScan()
  elseif screen == "lib" then drawLib()
  elseif screen == "detail" then drawDetail()
  elseif screen == "kbd" then drawKbd()
  elseif screen == "confirm" then drawConfirm()
  end
  return 0
end

return { init = init, run = run }
