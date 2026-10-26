-- toolName = TNS|BuWizz Connect|TNE
---------------------------------------------------------------------------
-- BuWizz Connect
-- Verbinden, Benennen und Zuordnen von BuWizz 2.0 / 3.0 pro Modell
-- fuer die MC BuWizz Bridge (internes CRSF-Modul der Flysky Paladin PL18EV)
--
-- (c) MisterCreators Custom MOCs - mistercreator.de
---------------------------------------------------------------------------

local VERSION = "1.0"
local BRAND = "MisterCreators Custom MOCs"

local FRAME = 0x8C          -- eigener CRSF-Frame-Typ der Bridge
local ADDR_MODULE = 0xEE
local ADDR_RADIO = 0xEA
local LIB_MAX = 16

-- Farben (Logo: Orange #FA8237, Anthrazit #1E1E23)
local C_BG, C_CARD, C_CARD2, C_ORANGE, C_TEXT, C_GREY, C_GREEN, C_RED, C_DARK

local W, H = LCD_W or 480, LCD_H or 320

local POWER_TXT = { [0] = "Slow", "Normal", "Fast", "Ludicrous" }

---------------------------------------------------------------------------
-- Zustand
---------------------------------------------------------------------------
local bridge = { ok = false, model = 0, scanState = 0, scanCount = 0, libCount = 0,
                 ver = -1, slots = {}, lastRx = 0 }
local lib = {}            -- [0..15] Geräteliste
local libVer = -2         -- Version der geladenen Geräteliste
local scan = {}           -- Suchergebnisse
local scanPhase = "idle"  -- idle | req | run | done
local queue = {}          -- ausgehende Anfragen
local startTime = 0
local lastStatus = 0

local screen = "main"     -- main | scan | lib | detail | kbd | confirm
local detailIdx = nil
local page = 0
local toast, toastUntil = nil, 0
local kbd = { text = "", shift = true }
local hits = {}           -- Touch-Flaechen des letzten Bildes

---------------------------------------------------------------------------
-- Hilfen
---------------------------------------------------------------------------
local function now() return getTime() end   -- 10 ms

local function s8(b)
  if b and b > 127 then return b - 256 end
  return b or 0
end

local function showToast(msg)
  toast = msg
  toastUntil = now() + 250
end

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
  local e = lib[idx]
  if e and e.used then return e.name end
  return "BuWizz"
end

---------------------------------------------------------------------------
-- Kommunikation
---------------------------------------------------------------------------
local RC_TXT = {
  [-1] = "Modell ist voll (max. 4 BuWizz)",
  [-2] = "Nicht genug Kanäle frei (max. 16)",
  [-3] = "Geräteliste voll (max. 16)",
  [-4] = "Ungültige Auswahl",
}

local function handleFrame(d)
  if d[1] ~= ADDR_RADIO or d[2] ~= ADDR_MODULE then return end
  local cmd = d[3] - 0x80
  bridge.ok = true
  bridge.lastRx = now()

  if cmd == 0x01 then
    bridge.model = d[4]
    bridge.scanState = d[5]
    bridge.scanCount = d[6]
    bridge.libCount = d[7]
    bridge.ver = d[8] + d[9] * 256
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
        level = math.floor(flags / 2) % 4,
        first = (d[o + 9] or 0) + 1,
        count = d[o + 10] or 0,
      }
    end
    bridge.slots = slots
    -- Geräteliste neu laden, wenn sich etwas geaendert hat
    if bridge.ver ~= libVer then
      libVer = bridge.ver
      for i = 0, LIB_MAX - 1 do send(0x02, { i }) end
    end
    -- Suchergebnisse holen, sobald die Suche fertig ist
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
    if rc >= 0 then showToast("Zum Modell hinzugefügt")
    else showToast(RC_TXT[rc] or "Fehler") end
    libVer = -2

  elseif cmd == 0x08 then
    local rc = s8(d[4])
    if rc < 0 then showToast(RC_TXT[rc] or "Fehler") end

  elseif cmd >= 0x06 and cmd <= 0x0C then
    if s8(d[4]) < 0 then showToast("Aktion nicht möglich") end
  end
end

local function comm()
  -- empfangen
  for _ = 1, 20 do
    local cmd, data = crossfireTelemetryPop()
    if cmd == nil then break end
    if cmd == FRAME and data then handleFrame(data) end
  end

  local t = now()
  if bridge.ok and t - bridge.lastRx > 300 then bridge.ok = false end

  -- regelmaessig Status abfragen
  if t - lastStatus > 40 and not queueHas(0x01) and #queue < 4 then
    send(0x01)
    lastStatus = t
  end

  -- senden (eine Nachricht pro Durchlauf)
  if #queue > 0 then
    local avail = crossfireTelemetryPush()
    if avail then
      local m = table.remove(queue, 1)
      crossfireTelemetryPush(FRAME, m)
    elseif avail == nil then
      queue = {}   -- kein CRSF-Modul aktiv
    end
  end
end

local function crsfActive()
  return crossfireTelemetryPush() ~= nil
end

---------------------------------------------------------------------------
-- Zeichnen
---------------------------------------------------------------------------
local function hit(x, y, w, h, fn)
  hits[#hits + 1] = { x = x, y = y, w = w, h = h, fn = fn }
end

local function box(x, y, w, h, color)
  lcd.drawFilledRectangle(x, y, w, h, color)
end

local function text(x, y, s, flags)
  lcd.drawText(x, y, s, flags or 0)
end

local function button(x, y, w, h, label, fn, style)
  local bg = C_CARD2
  local fg = C_TEXT
  if style == "primary" then bg = C_ORANGE; fg = C_DARK
  elseif style == "danger" then bg = C_RED
  elseif style == "off" then fg = C_GREY end
  box(x, y, w, h, bg)
  text(x + w / 2, y + h / 2, label, CENTER + VCENTER + fg)
  if fn and style ~= "off" then hit(x, y, w, h, fn) end
end

local function header(title, sub, backFn)
  box(0, 0, W, 46, C_DARK)
  box(0, 44, W, 2, C_ORANGE)
  text(12, 5, title, BOLD + C_ORANGE)
  text(12, 26, sub or ("by " .. BRAND), SMLSIZE + C_GREY)
  -- Schliessen / Zurueck oben rechts (PL18 hat keine Return-Taste)
  box(W - 48, 5, 40, 34, C_CARD2)
  text(W - 28, 22, backFn and "<" or "X", CENTER + VCENTER + BOLD + C_TEXT)
  hit(W - 56, 0, 56, 44, backFn or function() return "exit" end)
end

local function rssiBars(x, y, rssi)
  local q = 0
  if rssi ~= 0 then
    if rssi > -60 then q = 4 elseif rssi > -70 then q = 3 elseif rssi > -80 then q = 2 else q = 1 end
  end
  for i = 1, 4 do
    local bh = 3 + i * 3
    box(x + (i - 1) * 5, y + 15 - bh, 3, bh, i <= q and C_TEXT or C_CARD2)
  end
end

local function drawToast()
  if toast and now() < toastUntil then
    local tw = W - 60
    box(30, H - 92, tw, 34, C_ORANGE)
    text(W / 2, H - 75, toast, CENTER + VCENTER + C_DARK)
  end
end

local function pager(total, perPage, y)
  local pages = math.max(1, math.ceil(total / perPage))
  if page >= pages then page = pages - 1 end
  if pages <= 1 then return end
  button(W - 116, y, 50, 30, "<", function() if page > 0 then page = page - 1 end end,
         page > 0 and "on" or "off")
  text(W - 128, y + 15, (page + 1) .. "/" .. pages, RIGHT + VCENTER + SMLSIZE + C_GREY)
  button(W - 60, y, 50, 30, ">", function() if page < pages - 1 then page = page + 1 end end,
         page < pages - 1 and "on" or "off")
end

---------------------------------------------------------------------------
-- Bildschirme
---------------------------------------------------------------------------
local function openDetail(idx)
  detailIdx = idx
  screen = "detail"
end

local function startScan()
  scan = {}
  scanPhase = "req"
  send(0x03, { 5 })
  screen = "scan"
  page = 0
end

local function drawNoBridge()
  local y = 70
  if not crsfActive() then
    text(W / 2, y, "Internes HF ist in diesem Modell nicht aktiv.", CENTER + C_TEXT)
    text(W / 2, y + 26, "Modell > Internes HF > CRSF einschalten.", CENTER + SMLSIZE + C_GREY)
  else
    text(W / 2, y, "Keine Antwort von der MC BuWizz Bridge.", CENTER + C_TEXT)
    text(W / 2, y + 26, "Ist die Bridge angeschlossen und eingeschaltet?", CENTER + SMLSIZE + C_GREY)
  end
end

local function drawMain()
  header("BuWizz Connect", "Empfänger-Nr. " .. bridge.model .. "  |  by " .. BRAND)
  if not bridge.ok then
    drawNoBridge()
    return
  end

  local slots = bridge.slots
  if #slots == 0 then
    text(W / 2, 90, "Diesem Modell ist noch kein BuWizz zugeordnet.", CENTER + C_TEXT)
    text(W / 2, 116, "Tippe auf  + BuWizz hinzufügen.", CENTER + SMLSIZE + C_GREY)
    text(W / 2, 160, "Tipp: Jedes Modell braucht eine eigene Empfänger-Nr.", CENTER + SMLSIZE + C_GREY)
    text(W / 2, 178, "(Modell > Internes HF > Empfänger)", CENTER + SMLSIZE + C_GREY)
  end

  local y = 50
  for s = 1, #slots do
    local sl = slots[s]
    local ch = 50
    box(8, y, W - 16, ch, C_CARD)
    local stripe, state = C_GREY, "getrennt"
    if sl.link == 2 then stripe, state = C_GREEN, "verbunden"
    elseif sl.link == 1 then stripe, state = C_ORANGE, "verbindet ..." end
    if sl.err then stripe, state = C_RED, "Fehler!" end
    box(8, y, 6, ch, stripe)
    text(24, y + 4, devName(sl.lib), BOLD + C_TEXT)
    local info = "BuWizz " .. modelTxt(sl.model) .. "   CH" .. sl.first .. "-" .. (sl.first + sl.count - 1)
    if sl.link == 2 then
      info = info .. "   " .. string.format("%.2f V", sl.volt) .. "   " .. string.format("%.1f A", sl.amp)
    end
    text(24, y + 28, info, SMLSIZE + C_GREY)
    text(W - 60, y + 4, state, RIGHT + SMLSIZE + stripe)
    if sl.link == 2 then rssiBars(W - 44, y + 4, sl.rssi) end
    local libIdx = sl.lib
    hit(8, y, W - 16, ch, function() openDetail(libIdx) end)
    y = y + ch + 4
  end

  local by = H - 48
  button(8, by, (W - 24) / 2, 40, "+ BuWizz hinzufügen", startScan,
         #slots < 4 and "primary" or "off")
  button(16 + (W - 24) / 2, by, (W - 24) / 2, 40, "Alle BuWizz", function()
    screen = "lib"
    page = 0
  end)
end

local function drawScan()
  header("BuWizz suchen", "BuWizz einschalten - App darf nicht verbunden sein",
         function() screen = "main" end)
  if not bridge.ok then drawNoBridge() return end

  if scanPhase == "req" or scanPhase == "run" then
    local dots = string.rep(".", math.floor(now() / 50) % 4)
    text(W / 2, 110, "Suche läuft" .. dots, CENTER + MIDSIZE + C_TEXT)
    text(W / 2, 146, "ca. 5 Sekunden", CENTER + SMLSIZE + C_GREY)
    return
  end

  local per = 4
  pager(#scan, per, 50)
  if #scan == 0 then
    text(W / 2, 110, "Kein BuWizz gefunden.", CENTER + C_TEXT)
    text(W / 2, 136, "Eingeschaltet? Nicht mit der App verbunden?", CENTER + SMLSIZE + C_GREY)
  end
  local y = 86
  for k = page * per + 1, math.min(#scan, page * per + per) do
    local e = scan[k]
    if e then
      box(8, y, W - 16, 44, C_CARD)
      local nm = e.lib and devName(e.lib) or ((e.name ~= "" and e.name) or "BuWizz")
      text(20, y + 4, nm, BOLD + C_TEXT)
      local sub = "BuWizz " .. modelTxt(e.model) .. "   " .. e.rssi .. " dBm"
      if e.lib then
        local le = lib[e.lib]
        if le and le.slot then sub = sub .. "   - schon in diesem Modell"
        else sub = sub .. "   - bekannt" end
      else
        sub = sub .. "   - neu"
      end
      text(20, y + 25, sub, SMLSIZE + C_GREY)
      rssiBars(W - 120, y + 14, e.rssi)
      text(W - 24, y + 22, "+", RIGHT + VCENTER + MIDSIZE + C_ORANGE)
      local si = e.i
      hit(8, y, W - 16, 44, function()
        send(0x05, { si })
        screen = "main"
      end)
      y = y + 48
    end
  end
  button(8, H - 48, W - 16, 40, "Erneut suchen", startScan, "primary")
end

local function drawLib()
  header("Alle BuWizz", "Bekannte Geräte - antippen zum Bearbeiten",
         function() screen = "main"; page = 0 end)
  if not bridge.ok then drawNoBridge() return end

  local list = {}
  for i = 0, LIB_MAX - 1 do
    if lib[i] and lib[i].used then list[#list + 1] = lib[i] end
  end
  local per = 4
  pager(#list, per, 50)
  if #list == 0 then
    text(W / 2, 110, "Noch keine BuWizz bekannt.", CENTER + C_TEXT)
  end
  local y = 86
  for k = page * per + 1, math.min(#list, page * per + per) do
    local e = list[k]
    box(8, y, W - 16, 44, C_CARD)
    text(20, y + 4, e.name, BOLD + C_TEXT)
    local sub = "BuWizz " .. modelTxt(e.model) .. "   Leistung " .. (POWER_TXT[e.power] or "?")
    text(20, y + 25, sub, SMLSIZE + C_GREY)
    if e.slot then text(W - 24, y + 14, "in diesem Modell", RIGHT + SMLSIZE + C_ORANGE) end
    local idx = e.idx
    hit(8, y, W - 16, 44, function() openDetail(idx) end)
    y = y + 48
  end
  button(8, H - 48, W - 16, 40, "+ Neuen BuWizz suchen", startScan, "primary")
end

local function slotOf(idx)
  for s = 1, #bridge.slots do
    if bridge.slots[s].lib == idx then return s, bridge.slots[s] end
  end
  return nil
end

local function drawDetail()
  local e = lib[detailIdx]
  header(e and e.name or "BuWizz", e and ("BuWizz " .. modelTxt(e.model)) or "",
         function() screen = "main" end)
  if not e or not e.used then
    text(W / 2, 110, "Gerät nicht mehr vorhanden.", CENTER + C_TEXT)
    return
  end
  local idx = e.idx
  local s, sl = slotOf(idx)

  -- Statuszeile
  local st = "nicht in diesem Modell"
  if sl then
    st = "Platz " .. s .. "  |  CH" .. sl.first .. "-" .. (sl.first + sl.count - 1)
    if sl.link == 2 then st = st .. "  |  verbunden  " .. string.format("%.2f V", sl.volt)
    elseif sl.link == 1 then st = st .. "  |  verbindet ..."
    else st = st .. "  |  getrennt" end
  end
  text(12, 52, st, SMLSIZE + C_GREY)

  local bw, bh = (W - 24) / 2, 42
  local x1, x2 = 8, 16 + bw
  local y = 76

  button(x1, y, bw, bh, "Umbenennen", function()
    kbd.text = e.name
    kbd.shift = false
    screen = "kbd"
  end)
  if sl then
    button(x2, y, bw, bh, "Aus Modell entfernen", function() send(0x08, { idx, 0 }) end)
  else
    button(x2, y, bw, bh, "Zu Modell hinzufügen", function() send(0x08, { idx, 1 }) end, "primary")
  end
  y = y + bh + 6

  if sl then
    if sl.link == 0 then
      button(x1, y, bw, bh, "Verbinden", function() send(0x09, { idx, 1 }) end, "primary")
    else
      button(x1, y, bw, bh, "Trennen", function() send(0x09, { idx, 0 }) end)
    end
  else
    button(x1, y, bw, bh, "Verbinden", nil, "off")
  end
  button(x2, y, bw, bh, "Blinken (3.0)", function()
    send(0x0C, { idx })
    showToast("Die LEDs des BuWizz blinken")
  end, (sl and sl.link == 2 and e.model == 3) and "on" or "off")
  y = y + bh + 6

  button(x1, y, bw, bh, "Leistung: " .. (POWER_TXT[e.power] or "?"), function()
    local p = (e.power + 1) % 4
    e.power = p
    send(0x0A, { idx, p, e.stop })
  end)
  button(x2, y, bw, bh, "Stopp: " .. (e.stop == 1 and "Bremsen" or "Auslaufen"), function()
    local v = 1 - e.stop
    e.stop = v
    send(0x0A, { idx, e.power, v })
  end)
  y = y + bh + 6

  button(x1, y, bw / 2 - 3, bh, "Nach vorne", function() send(0x0B, { idx, 0 }) end,
         (s and s > 1) and "on" or "off")
  button(x1 + bw / 2 + 3, y, bw / 2 - 3, bh, "Nach hinten", function() send(0x0B, { idx, 1 }) end,
         (s and s < #bridge.slots) and "on" or "off")
  button(x2, y, bw, bh, "Vergessen", function() screen = "confirm" end, "danger")

  text(12, H - 18, "Reihenfolge = Kanalblöcke: 3.0 belegt 6, 2.0 belegt 4 Kanäle",
       SMLSIZE + C_GREY)
end

local function drawConfirm()
  local e = lib[detailIdx]
  header("Vergessen?", nil, function() screen = "detail" end)
  local nm = e and e.name or "BuWizz"
  text(W / 2, 100, '"' .. nm .. '" wirklich vergessen?', CENTER + C_TEXT)
  text(W / 2, 128, "Er wird aus allen Modellen entfernt.", CENTER + SMLSIZE + C_GREY)
  local bw = (W - 24) / 2
  button(8, 180, bw, 44, "Abbrechen", function() screen = "detail" end)
  button(16 + bw, 180, bw, 44, "Vergessen", function()
    send(0x07, { detailIdx })
    screen = "lib"
    page = 0
  end, "danger")
end

-- Bildschirmtastatur
local KEYS = {
  "1234567890",
  "QWERTZUIOP",
  "ASDFGHJKL-",
  "YXCVBNM_.#",
}

local function drawKbd()
  header("Name eingeben", "max. 16 Zeichen", function() screen = "detail" end)
  box(8, 50, W - 16, 36, C_CARD)
  local cursor = (math.floor(now() / 50) % 2 == 0) and "_" or " "
  text(18, 68, kbd.text .. cursor, VCENTER + MIDSIZE + C_TEXT)

  local kw, kh, gap = (W - 16 - 9 * 4) / 10, 36, 4
  local y = 94
  for r = 1, #KEYS do
    local row = KEYS[r]
    for c = 1, #row do
      local ch = string.sub(row, c, c)
      if not kbd.shift then ch = string.lower(ch) end
      local x = 8 + (c - 1) * (kw + gap)
      local key = ch
      button(x, y, kw, kh, ch, function()
        if #kbd.text < 16 then kbd.text = kbd.text .. key end
      end)
    end
    y = y + kh + gap
  end
  local bw = (W - 16 - 3 * gap) / 4
  button(8, y, bw, kh, kbd.shift and "ABC" or "abc", function() kbd.shift = not kbd.shift end)
  button(8 + (bw + gap), y, bw, kh, "Leer", function()
    if #kbd.text < 16 then kbd.text = kbd.text .. " " end
  end)
  button(8 + 2 * (bw + gap), y, bw, kh, "<-", function()
    kbd.text = string.sub(kbd.text, 1, -2)
  end)
  button(8 + 3 * (bw + gap), y, bw, kh, "OK", function()
    -- EdgeTX-Lua hat keine String-Methoden (s:gsub), daher string.gsub
    local name = string.gsub(kbd.text, "^%s+", "")
    name = string.gsub(name, "%s+$", "")
    if #name == 0 then
      showToast("Name darf nicht leer sein")
      return
    end
    local args = { detailIdx }
    for i = 1, #name do args[#args + 1] = string.byte(name, i) end
    send(0x06, args)
    if lib[detailIdx] then lib[detailIdx].name = name end
    screen = "detail"
  end, "primary")
end

---------------------------------------------------------------------------
-- EdgeTX-Schnittstelle
---------------------------------------------------------------------------
local function init()
  C_BG = lcd.RGB(0x1E, 0x1E, 0x23)
  C_DARK = lcd.RGB(0x16, 0x16, 0x1A)
  C_CARD = lcd.RGB(0x2A, 0x2A, 0x31)
  C_CARD2 = lcd.RGB(0x3A, 0x3A, 0x43)
  C_ORANGE = lcd.RGB(0xFA, 0x82, 0x37)
  C_TEXT = lcd.RGB(0xF2, 0xF2, 0xF2)
  C_GREY = lcd.RGB(0x9A, 0x9A, 0xA4)
  C_GREEN = lcd.RGB(0x4C, 0xC2, 0x6B)
  C_RED = lcd.RGB(0xE0, 0x50, 0x50)
  startTime = now()
  send(0x01)
end

local function run(event, touchState)
  -- Eingaben gegen das zuletzt gezeichnete Bild pruefen
  if event == EVT_VIRTUAL_EXIT then
    if screen == "main" then return 1 end
    if screen == "kbd" or screen == "confirm" then screen = "detail"
    else screen = "main" end
  elseif event == EVT_TOUCH_TAP and touchState then
    for i = #hits, 1, -1 do
      local h = hits[i]
      if touchState.x >= h.x and touchState.x < h.x + h.w and
         touchState.y >= h.y and touchState.y < h.y + h.h then
        if h.fn() == "exit" then return 1 end
        break
      end
    end
  end

  comm()

  hits = {}
  lcd.clear(C_BG)
  if screen == "main" then drawMain()
  elseif screen == "scan" then drawScan()
  elseif screen == "lib" then drawLib()
  elseif screen == "detail" then drawDetail()
  elseif screen == "kbd" then drawKbd()
  elseif screen == "confirm" then drawConfirm()
  end
  drawToast()
  text(W - 6, H - 14, "v" .. VERSION, RIGHT + SMLSIZE + C_CARD2)
  return 0
end

return { init = init, run = run }
