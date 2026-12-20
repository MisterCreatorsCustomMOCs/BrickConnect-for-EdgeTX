-- Brick Connect v2.6 for EdgeTX (Flysky Paladin PL18 / PL18EV)
-- Pairs, names and assigns BuWizz 2.0 / 3.0, SBrick / SBrick Plus and
-- LEGO Powered Up hubs (Technic, City, BOOST Move Hub, DUPLO train) per model
-- through the MC Brick Bridge (internal CRSF module on the Bluetooth port).
--
-- Every model (receiver number) has its own list of up to 8 devices.
-- On start the tool checks that no other model on the SD card uses the same
-- receiver number and offers the next free one.
-- Channels are assigned in list order (max. 16): BuWizz 3.0 = 6,
-- BuWizz 2.0 / SBrick / Technic Hub / BOOST = 4, DUPLO train = 3, City Hub = 2.
--
-- Firmware screen: updates the bridge itself from /BRICKBRIDGE/*-ota.bin
-- (bridge 2.3 or newer). The update code is in BrickConnect/update.lua and is
-- only loaded while that screen is open.
--
-- Handy screen (bridge 2.4 or newer): switches the optional Handy-Display
-- module of the bridge on and off (own WLAN with a live web page for the phone)
-- and shows WLAN name, password and address.
--
-- by MisterCreators Custom MOCs - mistercreator.de
--
-- Install: /SCRIPTS/TOOLS/BrickConnect.lua
--          /SCRIPTS/TOOLS/BrickConnect/update.lua
local toolName = "TNS|Brick Connect|TNE"

local APP_NAME = "Brick Connect"
local VERSION  = "v2.6"
local AUTHOR   = "MisterCreators Custom MOCs"

---------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------
local CFG = {
  cfgFile  = "/SCRIPTS/TOOLS/BrickConnect.cfg",
  scanTime = 5,                 -- seconds
}

local FRAME       = 0x8C        -- CRSF frame type of the bridge
local ADDR_MODULE = 0xEE
local ADDR_RADIO  = 0xEA
local LIB_MAX     = 100         -- updated from the bridge (INFO)
local SLOTS_MAX   = 8
local PER_PAGE    = 4           -- devices per page on the main screen
local MODELS_DIR  = "/MODELS"
local RX_MAX      = 63          -- highest receiver number (bridge: 0..63)
local FW_DIR      = "/BRICKBRIDGE"                        -- bridge firmware (-ota.bin)
local UPD_FILE    = "/SCRIPTS/TOOLS/BrickConnect/update.lua"

---------------------------------------------------------------------
-- Texts
---------------------------------------------------------------------
local TXT = {
  de = {
    receiver = "Empfänger-Nr. %d",
    rxTitle = "Empfänger-Nr. doppelt",
    rxQ1 = "Empfänger-Nr. %d wird auch von  %s  benutzt.",
    rxQ2 = "Modelle mit derselben Nummer teilen sich ihre Geräte.",
    rxQ3 = "Mit Nr. %d bekommt dieses Modell eine eigene, leere Geräteliste.",
    rxTake = "Nr. %d nehmen", rxKeep = "Beibehalten", rxSet = "Empfänger-Nr. %d eingestellt",
    rxMore = "%s und %d weitere", rxFull = "Keine freie Empfänger-Nr. mehr",
    noRf1 = "Internes HF ist in diesem Modell nicht aktiv.",
    noRf2 = "Modell > Internes HF > CRSF einschalten.",
    noBridge1 = "Keine Antwort von der MC Brick Bridge.",
    noBridge2 = "Ist die Bridge angeschlossen und eingeschaltet?",
    oldFw1 = "Die Bridge hat noch die alte Firmware (1.x).",
    oldFw2 = "Bitte MC Brick Bridge 2.0 flashen.",
    empty1 = "Diesem Modell ist noch kein Gerät zugeordnet.",
    empty2 = "Tippe unten auf  + Gerät.",
    empty3 = "Jedes Modell braucht eine eigene Empfänger-Nr.",
    empty4 = "(Modell > Internes HF > Empfänger)",
    connected = "verbunden", connecting = "verbindet ...", off = "getrennt", err = "Fehler!",
    calibrating = "kalibriert ...",
    add = "+ Gerät", all = "Alle Geräte",
    scanTitle = "Geräte suchen", scanning = "Suche läuft", scanHint = "ca. %d Sekunden",
    scanTip = "Gerät einschalten (LEGO-Hub: Knopf drücken). Keine App verbunden.",
    noneFound1 = "Kein Gerät gefunden.",
    noneFound2 = "Eingeschaltet? Nicht mit einer App verbunden?",
    again = "Erneut suchen",
    known = "bekannt", new = "neu", inModel = "in diesem Modell",
    libTitle = "Alle Geräte", libEmpty = "Noch keine Geräte bekannt.", searchNew = "+ Neues Gerät suchen",
    power = "Leistung", stop = "Stopp", brake = "Bremsen", coast = "Auslaufen",
    rename = "Umbenennen", addModel = "Zu Modell hinzufügen", remModel = "Aus Modell entfernen",
    connect = "Verbinden", disconnect = "Trennen", identify = "Blinken",
    up = "Nach vorne", down = "Nach hinten", forget = "Vergessen", ports = "Ports",
    notInModel = "nicht in diesem Modell", slot = "Platz %d",
    orderHint = "Reihenfolge = Kanäle, zusammen max. 16",
    gone = "Gerät nicht mehr vorhanden.",
    forgetTitle = "Vergessen?", forgetQ = '"%s" wirklich vergessen?',
    forgetHint = "Das Gerät wird aus allen Modellen entfernt.", cancel = "Abbrechen",
    nameTitle = "Name eingeben", nameHint = "max. 16 Zeichen", space = "Leer", ok = "OK",
    nameEmpty = "Der Name darf nicht leer sein",
    blinking = "Das Gerät blinkt", noBlink = "Dieses Gerät kann nicht blinken",
    added = "Zum Modell hinzugefügt", failed = "Aktion nicht möglich",
    rc1 = "Modell ist voll (max. 8 Geräte)", rc2 = "Nicht genug Kanäle frei (max. 16)",
    rc3 = "Geräteliste ist voll (max. 100)", rc4 = "Ungültige Auswahl",
    portsTitle = "Ports", notConn = "Nicht verbunden - Hub einschalten.",
    nothing = "nichts angeschlossen", modePower = "Leistung", modeServo = "Servo",
    modeServo90 = "Servo 90", svCal = "sucht die Anschläge ...", svOk = "Servo bereit",
    svFail = "keine Anschläge gefunden - fährt als Leistung", svNoEnc = "kein Motor mit Encoder",
    recal = "Neu kalibrieren", recalDone = "Servos werden neu kalibriert",
    servoHint1 = "Servo: fährt beim Verbinden an beide Anschläge,",
    servoHint2 = "Mitte = Null.  Servo 90: +/-90 Grad, ohne Anschlag",
    pfPort = "Power Functions - immer Leistung",
    duploMotor = "Fahrmotor", duploLight = "Licht: hoch weiß, runter rot",
    duploSound = "Sound: hoch Hupe, runter Dampf",
    angular = "Winkelmotor",
    fwBtn = "Firmware", fwNew = "Update!", fwAvail = "Bridge-Update verfügbar: %s",
    noModule = "update.lua fehlt in /SCRIPTS/TOOLS/BrickConnect",
    phoneBtn = "Handy", phoneTitle = "Handy-Display",
    phoneSub = "Live-Anzeige auf dem Handy, ohne App",
    phoneNeedFw = "Dafür braucht die Bridge Firmware 2.4 oder neuer.",
    phoneNeedFw2 = "Update über den Firmware-Knopf.",
    phStOff = "Aus", phStOn = "An - WLAN aktiv", phStTimeout = "Pausiert - %d Min. kein Handy verbunden",
    phStErr = "Konnte nicht starten (zu wenig Speicher)",
    phOn = "Einschalten", phOff = "Ausschalten", phRestart = "WLAN wieder starten",
    phWlan = "WLAN", phPw = "Passwort", phAddr = "Adresse", phClients = "Handys verbunden",
    phHint1 = "Handy mit dem WLAN verbinden, die Seite öffnet sich meist selbst.",
    phHint2 = "Sonst im Browser 192.168.4.1 aufrufen.", phTimeoutHint = "Startet beim nächsten Einschalten der Bridge wieder.",
    phOffHint1 = "Ist es aus, läuft auf der Bridge kein WLAN.",
    phOffHint2 = "Die Einstellung bleibt nach dem Ausschalten der Funke erhalten.",
  },
  en = {
    receiver = "Receiver %d",
    rxTitle = "Receiver number used twice",
    rxQ1 = "Receiver %d is also used by  %s.",
    rxQ2 = "Models with the same number share their devices.",
    rxQ3 = "With no. %d this model gets its own, empty device list.",
    rxTake = "Use no. %d", rxKeep = "Keep", rxSet = "Receiver number %d set",
    rxMore = "%s and %d more", rxFull = "No free receiver number left",
    noRf1 = "The internal RF module is off in this model.",
    noRf2 = "Model > Internal RF > CRSF.",
    noBridge1 = "No answer from the MC Brick Bridge.",
    noBridge2 = "Is the bridge connected and powered?",
    oldFw1 = "The bridge still runs the old firmware (1.x).",
    oldFw2 = "Please flash MC Brick Bridge 2.0.",
    empty1 = "No device is assigned to this model yet.",
    empty2 = "Tap  + Device  below.",
    empty3 = "Every model needs its own receiver number.",
    empty4 = "(Model > Internal RF > Receiver)",
    connected = "connected", connecting = "connecting ...", off = "disconnected", err = "Error!",
    calibrating = "calibrating ...",
    add = "+ Device", all = "All devices",
    scanTitle = "Search devices", scanning = "Searching", scanHint = "about %d seconds",
    scanTip = "Switch the device on (LEGO hub: press the button). No app connected.",
    noneFound1 = "No device found.",
    noneFound2 = "Switched on? Not connected to an app?",
    again = "Search again",
    known = "known", new = "new", inModel = "in this model",
    libTitle = "All devices", libEmpty = "No devices known yet.", searchNew = "+ Search new device",
    power = "Power", stop = "Stop", brake = "Brake", coast = "Coast",
    rename = "Rename", addModel = "Add to model", remModel = "Remove from model",
    connect = "Connect", disconnect = "Disconnect", identify = "Blink",
    up = "Move up", down = "Move down", forget = "Forget", ports = "Ports",
    notInModel = "not in this model", slot = "Slot %d",
    orderHint = "Order = channels, max. 16 together",
    gone = "Device no longer exists.",
    forgetTitle = "Forget?", forgetQ = 'Really forget "%s"?',
    forgetHint = "The device is removed from all models.", cancel = "Cancel",
    nameTitle = "Enter name", nameHint = "max. 16 characters", space = "Space", ok = "OK",
    nameEmpty = "The name must not be empty",
    blinking = "The device is blinking", noBlink = "This device can't blink",
    added = "Added to the model", failed = "Not possible",
    rc1 = "Model is full (max. 8 devices)", rc2 = "Not enough free channels (max. 16)",
    rc3 = "Device list is full (max. 100)", rc4 = "Invalid selection",
    portsTitle = "Ports", notConn = "Not connected - switch the hub on.",
    nothing = "nothing attached", modePower = "Power", modeServo = "Servo",
    modeServo90 = "Servo 90", svCal = "looking for the end stops ...", svOk = "servo ready",
    svFail = "no end stops found - runs as power", svNoEnc = "no motor with encoder",
    recal = "Calibrate again", recalDone = "Servos are calibrated again",
    servoHint1 = "Servo: runs to both end stops when connecting,",
    servoHint2 = "middle = centre.  Servo 90: +/-90 deg, no stops",
    pfPort = "Power Functions - always power",
    duploMotor = "Drive motor", duploLight = "Light: up white, down red",
    duploSound = "Sound: up horn, down steam",
    angular = "angular motor",
    fwBtn = "Firmware", fwNew = "Update!", fwAvail = "Bridge update available: %s",
    noModule = "update.lua missing in /SCRIPTS/TOOLS/BrickConnect",
    phoneBtn = "Phone", phoneTitle = "Phone display",
    phoneSub = "Live view on your phone, no app needed",
    phoneNeedFw = "This needs bridge firmware 2.4 or newer.",
    phoneNeedFw2 = "Update with the Firmware button.",
    phStOff = "Off", phStOn = "On - WLAN active", phStTimeout = "Paused - no phone for %d min",
    phStErr = "Could not start (not enough memory)",
    phOn = "Switch on", phOff = "Switch off", phRestart = "Start WLAN again",
    phWlan = "WLAN", phPw = "Password", phAddr = "Address", phClients = "Phones connected",
    phHint1 = "Connect the phone to the WLAN - the page usually opens by itself,",
    phHint2 = "otherwise open 192.168.4.1 in the browser.", phTimeoutHint = "Starts again the next time the bridge is switched on.",
    phOffHint1 = "When it is off, the bridge runs no WLAN.",
    phOffHint2 = "The setting is kept when the radio is switched off.",
  },
}

local POWER_BW = { [0] = "Slow", "Normal", "Fast", "Ludicrous" }
local POWER_PCT = { [0] = "40 %", "65 %", "85 %", "100 %" }

-- device types (same numbers as the bridge firmware)
local TYPES = {
  [0] = "BuWizz", [2] = "BuWizz 2.0", [3] = "BuWizz 3.0",
  [10] = "SBrick", [11] = "SBrick Plus",
  [20] = "Technic Hub", [21] = "City Hub", [22] = "BOOST Move Hub", [23] = "DUPLO Train",
}
local PORT_LETTERS = { "A", "B", "C", "D" }
local CHIPS = { [0] = "ESP32", [2] = "ESP32-S2", [5] = "ESP32-C3", [9] = "ESP32-S3" }

-- LEGO devices that can be attached to a hub port
local IO_NAMES = {
  [0x01] = "Motor M (PU)", [0x02] = "Train Motor", [0x08] = "Lights",
  [0x26] = "BOOST Motor", [0x27] = "Motor (intern)", [0x29] = "DUPLO Motor",
  [0x2E] = "Technic L Motor", [0x2F] = "Technic XL Motor",
  [0x30] = "SPIKE M", [0x31] = "SPIKE L", [0x41] = "SPIKE S",
  [0x4B] = "Technic M", [0x4C] = "Technic L",
}
local ANGULAR = { [0x30] = true, [0x31] = true, [0x41] = true, [0x4B] = true, [0x4C] = true }
local TACHO = { [0x26] = true, [0x27] = true, [0x2E] = true, [0x2F] = true, [0x30] = true,
                [0x31] = true, [0x41] = true, [0x4B] = true, [0x4C] = true, [0x56] = true, [0x57] = true }

---------------------------------------------------------------------
-- State
---------------------------------------------------------------------
local W, H
local C = {}
local lang = "en"
local screen = "main"     -- main | scan | lib | detail | ports | kbd | confirm | rxnum | fw | phone
local buttons = {}
local exitReq = false
local toast, toastUntil = nil, 0
local page = 0

local bridge = { ok = false, model = 0, scanState = 0, scanCount = 0, ver = -1,
                 nslots = 0, slots = {}, lastRx = 0, proto = nil, firstRx = 0,
                 fw = nil, chip = nil, ota = nil,    -- firmware version, chip, OTA possible
                 features = 0 }                      -- 2.4+: bit0 Handy-Display
local lib = {}            -- [0..23]
local libVer = -2
local scan = {}
local scanPhase = "idle"  -- idle | req | run | done
local queue = {}
local lastStatus = 0
local statusPage = 0
local lastInfo = 0
local lastPorts = 0
local portInfo = nil      -- answer of PORTS for the device in the detail screen
local detailIdx
local kbd = { text = "", shift = true }
local rx = nil            -- receiver number check: { cur, free, other, count }
local rxPush = nil        -- model select frame for the bridge (after a change)
local fwFiles = {}        -- bridge firmware files on the SD card
local fwHinted = false    -- "update available" shown once
local fw = nil            -- update module while the firmware screen is open
local web = nil           -- Handy-Display state (answer of 0x30)
local lastWeb = 0

local function T(k) return TXT[lang][k] or k end

---------------------------------------------------------------------
-- Helpers (same look as PortFinder)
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

local function typeTxt(t)
  if t == 23 and lang == "de" then return "DUPLO Zug" end
  return TYPES[t] or "?"
end

local function isLego(t) return t and t >= 20 and t <= 29 end
-- devices with the ports screen (port modes): LEGO hubs and BuWizz 3.0
local function hasPorts(t) return isLego(t) or t == 3 end
local function isBuWizz(t) return t == 0 or t == 2 or t == 3 end
local function canBlink(t) return t == 3 or isLego(t) end

local function powerTxt(e)
  if isBuWizz(e.type) then return POWER_BW[e.power] or "?" end
  return POWER_PCT[e.power] or "?"
end

local function devName(idx)
  local e = idx and lib[idx]
  if e and e.used then return e.name end
  return "?"
end

local function battTxt(sl)
  if sl.volt > 0 then
    local s = string.format("%.2f V", sl.volt)
    if sl.pct then s = s .. " " .. sl.pct .. "%" end
    return s
  end
  if sl.pct then return sl.pct .. " %" end
  return nil
end

local function cstr(d, from, to)
  local t = {}
  for i = from, to or #d do
    local b = d[i]
    if not b or b == 0 then break end
    t[#t + 1] = string.char(b)
  end
  return table.concat(t)
end

local function chipTxt(c)
  if c == nil then return "?" end
  return CHIPS[c] or ("Chip " .. c)
end

-- "2.3.0" -> comparable number
local function verNum(v)
  local a, b, c = string.match(v or "", "^(%d+)%.(%d+)%.?(%d*)")
  if not a then return 0 end
  return tonumber(a) * 10000 + tonumber(b) * 100 + (tonumber(c) or 0)
end

---------------------------------------------------------------------
-- Bridge firmware files on the SD card
---------------------------------------------------------------------
-- An ESP-IDF application image starts with 0xE9 (header), the chip id is at
-- byte 12/13 and the app description (magic 0xABCD5432) at byte 32:
-- version at 48 (32 bytes), project name at 80 (32 bytes).
local function readHeader(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = io.read(f, 112) or ""
  io.close(f)
  if #s < 112 then return nil end
  local d = { string.byte(s, 1, 112) }
  local e = { ok = false }
  if d[1] ~= 0xE9 then return e end
  if d[33] ~= 0x32 or d[34] ~= 0x54 or d[35] ~= 0xCD or d[36] ~= 0xAB then return e end
  e.chip = d[13] + d[14] * 256
  e.ver = cstr(d, 49, 80)
  e.project = cstr(d, 81, 112)
  e.ok = (e.project == "mc-brick-bridge")
  return e
end

local function scanFiles()
  local files = {}
  if not dir then return files end
  local it = dir(FW_DIR)          -- nil when the folder does not exist
  if not it then return files end
  for name in it do
    local low = string.lower(name)
    if string.sub(low, -4) == ".bin" then
      local path = FW_DIR .. "/" .. name
      local info = fstat and fstat(path)
      local size = info and info.size or 0
      local h = readHeader(path)
      files[#files + 1] = {
        name = name, path = path, size = size,
        ok = h and h.ok or false, chip = h and h.chip, ver = h and h.ver or "?",
      }
    end
  end
  table.sort(files, function(a, b) return verNum(a.ver) > verNum(b.ver) end)
  return files
end

-- newest firmware on the SD card that fits the bridge and is newer than its own
local function updateAvail()
  if not (bridge.ota and bridge.fw and bridge.chip ~= nil) then return nil end
  local cur = verNum(bridge.fw)
  for i = 1, #fwFiles do
    local e = fwFiles[i]
    if e.ok and e.chip == bridge.chip and verNum(e.ver) > cur then return e.ver end
  end
  return nil
end

---------------------------------------------------------------------
-- Config (language)
---------------------------------------------------------------------

-- language shared by all MisterCreators programs (wins over the own setting)
local LANG_FILE = "/SCRIPTS/mclang.txt"
local function sharedLang()
  local f = io.open(LANG_FILE, "r")
  if not f then return nil end
  local l = string.match(io.read(f, 64) or "", "lang=(%a%a)")
  io.close(f)
  if l == "de" or l == "en" then return l end
end
local function saveSharedLang(l)
  local f = io.open(LANG_FILE, "w")
  if f then io.write(f, "lang=" .. l .. "\n"); io.close(f) end
end

local function loadCfg()
  local hasLang = false
  local f = io.open(CFG.cfgFile, "r")
  if f then
    local s = io.read(f, 64) or ""
    io.close(f)
    if string.find(s, "lang=de", 1, true) then lang = "de"; hasLang = true
    elseif string.find(s, "lang=en", 1, true) then lang = "en"; hasLang = true end
  end
  local sl = sharedLang()
  if sl then lang = sl; hasLang = true end
  if not hasLang and getGeneralSettings then
    local ok, gs = pcall(getGeneralSettings)
    if ok and gs and type(gs.language) == "string" and
       string.lower(string.sub(gs.language, 1, 2)) == "de" then
      lang = "de"
    end
  end
end

local function saveCfg()
  if sharedLang() ~= lang then saveSharedLang(lang) end
  local f = io.open(CFG.cfgFile, "w")
  if f then
    io.write(f, "lang=" .. lang)
    io.close(f)
  end
end

---------------------------------------------------------------------
-- Bridge communication
---------------------------------------------------------------------
---------------------------------------------------------------------
-- Receiver number check
---------------------------------------------------------------------
-- The model files (/MODELS/*.yml) hold the receiver number of the internal
-- module in the header:   header: / modelId: / 0: / val: <n>
-- (a missing entry means 0).
local function readModelFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = io.read(f, 2048) or ""
  io.close(f)
  local name, id = nil, 0
  local inHeader, inId, idx = false, false, nil
  for line in string.gmatch(s, "[^\r\n]+") do
    local ind = string.len(string.match(line, "^%s*") or "")
    if ind == 0 then
      inHeader = (string.match(line, "^header:") ~= nil)
      inId = false
      if not inHeader and name then break end
    elseif inHeader then
      local n = string.match(line, "^%s+name:%s*\"(.*)\"%s*$") or string.match(line, "^%s+name:%s*(.-)%s*$")
      if n and not inId then name = n end
      if string.match(line, "^%s+modelId:") then
        inId, idx = true, nil
        id = 0
      elseif inId then
        local i = string.match(line, "^%s+(%d+):%s*$")
        if i then idx = tonumber(i) end
        local v = string.match(line, "^%s+val:%s*(%d+)")
        if v and idx == 0 then id = tonumber(v) end
        if not i and not v then inId = false end
      end
    end
  end
  return name, id
end

local function checkRxNum()
  if not (model and model.getModule and model.getInfo and dir) then return end
  local m = model.getModule(0)
  local info = model.getInfo()
  if not m or not info or m.modelId == nil then return end
  local cur = m.modelId
  local curFile = string.lower(info.filename or "")
  local it = dir(MODELS_DIR)
  if not it then return end
  local used = {}
  local other, count = nil, 0
  for fname in it do
    local low = string.lower(fname)
    if string.sub(low, -4) == ".yml" and low ~= curFile and low ~= "models.yml" then
      local name, id = readModelFile(MODELS_DIR .. "/" .. fname)
      if id then
        used[id] = true
        if id == cur then
          count = count + 1
          if not other then other = name or fname end
        end
      end
    end
  end
  if count == 0 then return end
  local free
  for n = 1, RX_MAX do
    if not used[n] then free = n; break end
  end
  rx = { cur = cur, free = free, other = other, count = count }
  screen = "rxnum"
end

-- CRC8 with polynomial 0xBA (CRSF command frames), plain arithmetic
local function crc8BA(t)
  local crc = 0
  for i = 1, #t do
    -- crc = crc xor byte
    local x, y, r, bit = crc, t[i], 0, 1
    for _ = 1, 8 do
      if (x % 2) ~= (y % 2) then r = r + bit end
      x, y, bit = math.floor(x / 2), math.floor(y / 2), bit * 2
    end
    crc = r
    for _ = 1, 8 do
      if crc >= 128 then
        local v, p2, rr, bb = (crc * 2) % 256, 0xBA, 0, 1
        for _ = 1, 8 do
          if (v % 2) ~= (p2 % 2) then rr = rr + bb end
          v, p2, bb = math.floor(v / 2), math.floor(p2 / 2), bb * 2
        end
        crc = rr
      else
        crc = (crc * 2) % 256
      end
    end
  end
  return crc
end

local function setRxNum(n)
  model.setModule(0, { modelId = n })
  -- tell the bridge right away (EdgeTX sends the number only after a model change)
  local data = { ADDR_MODULE, ADDR_RADIO, 0x10, 0x05, n, crc8BA({ 0x32, ADDR_MODULE, ADDR_RADIO, 0x10, 0x05, n }) }
  rxPush = data
  bridge.model = n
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

local RC = { [-1] = "rc1", [-2] = "rc2", [-3] = "rc3", [-4] = "rc4" }

local function handleStatus(d)
  bridge.model = d[4] or 0
  bridge.scanState = d[5] or 0
  bridge.scanCount = d[6] or 0
  bridge.ver = (d[8] or 0) + (d[9] or 0) * 256
  bridge.nslots = d[10] or 0
  local first, n = d[11] or 0, d[12] or 0
  for i = 1, n do
    local o = 12 + (i - 1) * 11
    local flags = d[o + 8] or 0
    local pct = d[o + 11]
    bridge.slots[first + i] = {
      lib = d[o + 1], link = d[o + 2], type = d[o + 3],
      volt = ((d[o + 4] or 0) + (d[o + 5] or 0) * 256) / 100,
      amp = (d[o + 6] or 0) / 10,
      rssi = s8(d[o + 7]),
      err = (flags % 2) == 1,
      cal = (math.floor(flags / 2) % 2) == 1,
      first = (d[o + 9] or 0) + 1,
      count = d[o + 10] or 0,
      pct = (pct and pct ~= 255) and pct or nil,
    }
  end
  for i = #bridge.slots, bridge.nslots + 1, -1 do bridge.slots[i] = nil end

  if bridge.ver ~= libVer then
    libVer = bridge.ver
    send(0x11)          -- which library entries are used? then only those are read
  end
  if scanPhase == "req" and bridge.scanState == 1 then scanPhase = "run" end
  if scanPhase == "run" and bridge.scanState == 2 then
    scanPhase = "done"
    scan = {}
    for i = 0, bridge.scanCount - 1 do send(0x04, { i }) end
  end
end

local function handleFrame(d)
  if d[1] ~= ADDR_RADIO or d[2] ~= ADDR_MODULE then return end
  local cmd = d[3] - 0x80
  if not bridge.ok then bridge.firstRx = getTime() end
  bridge.ok = true
  bridge.lastRx = getTime()

  if cmd == 0x0F then
    bridge.proto = d[10] or 2
    SLOTS_MAX = d[7] or SLOTS_MAX
    LIB_MAX = d[8] or LIB_MAX
    bridge.fw = string.format("%d.%d.%d", d[4] or 0, d[5] or 0, d[6] or 0)
    bridge.chip = d[11]
    bridge.ota = (d[12] == 1)          -- 2.3+: update from the radio possible
    bridge.features = d[13] or 0       -- 2.4+: bit0 Handy-Display
    if not fwHinted then
      local v = updateAvail()
      if v then toastMsg(string.format(T("fwAvail"), v)) end
      fwHinted = true
    end
  elseif not bridge.proto then
    return              -- old firmware: the frames have a different layout

  elseif cmd == 0x01 then
    handleStatus(d)

  elseif cmd == 0x02 then
    local idx = d[4]
    local pm = {}
    for k = 1, 6 do pm[k] = d[16 + k] or 0 end
    lib[idx] = {
      idx = idx, used = d[5] == 1, type = d[6], power = d[7], stop = d[8],
      slot = (d[9] ~= 0xFF) and d[9] or nil, disabled = d[10] == 1,
      pmode = pm,
      name = readString(d, 23),
    }

  elseif cmd == 0x04 then
    local i = d[4]
    scan[i + 1] = {
      i = i, type = d[6], rssi = s8(d[7]),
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

  elseif cmd == 0x0C then
    if s8(d[4]) < 0 then toastMsg(T("noBlink")) else toastMsg(T("blinking")) end

  elseif cmd == 0x11 then
    local max = d[4] or LIB_MAX
    for i = 0, max - 1 do
      local b = d[5 + math.floor(i / 8)] or 0
      if math.floor(b / 2 ^ (i % 8)) % 2 == 1 then
        send(0x02, { i })
      else
        lib[i] = nil
      end
    end

  elseif cmd == 0x30 then
    local ssid = cstr(d, 8)
    web = { en = d[4] == 1, state = d[5] or 0, clients = d[6] or 0, timeout = d[7] or 10,
            ssid = ssid, pw = cstr(d, 9 + #ssid) }

  elseif cmd == 0x31 then
    if s8(d[4]) < 0 then toastMsg(T("failed")) end
    lastWeb = 0          -- read the new state right away

  elseif cmd == 0x10 then
    local p = { idx = d[4], conn = d[5] == 1, n = d[6] or 0, io = {}, sv = {} }
    for k = 1, p.n do
      local o = 6 + (k - 1) * 3
      p.io[k] = (d[o + 1] or 0) + (d[o + 2] or 0) * 256
      p.sv[k] = d[o + 3] or 0
    end
    portInfo = p

  elseif cmd >= 0x06 and cmd <= 0x0E then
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
  if bridge.ok and t - bridge.lastRx > 300 then
    bridge.ok = false
    bridge.proto = nil
  end

  -- firmware info (also tells a new bridge from an old one)
  if not bridge.proto and t - lastInfo > 100 and not queueHas(0x0F) then
    send(0x0F)
    lastInfo = t
  end

  if t - lastStatus > 40 and not queueHas(0x01) and #queue < 4 then
    -- page 1 (slots 5-8) only when the model has more than 4 devices
    if bridge.nslots <= PER_PAGE then statusPage = 0 end
    send(0x01, { statusPage })
    if bridge.nslots > PER_PAGE then statusPage = 1 - statusPage end
    lastStatus = t
  end

  if screen == "phone" and t - lastWeb > 50 and not queueHas(0x30) and #queue < 4 then
    send(0x30)
    lastWeb = t
  end

  if screen == "ports" and detailIdx and t - lastPorts > 50 and not queueHas(0x10) and #queue < 4 then
    send(0x10, { detailIdx })
    lastPorts = t
  end

  if rxPush then
    local avail = crossfireTelemetryPush()
    if avail then
      crossfireTelemetryPush(0x32, rxPush)
      rxPush = nil
      lastStatus = 0     -- show the (new) device list right away
    elseif avail == nil then
      rxPush = nil
    end
  elseif #queue > 0 then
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

local function bridgeReady()
  return bridge.ok and bridge.proto ~= nil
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
  addBtn(x, 0, bw, 38, function()
    if fw then fw.onClose() end      -- stops a running bridge update first
    exitReq = true
  end)
end

local function titleBar(title, backFn, sub)
  rect(0, 0, W, 38, C.bar)
  local tx = 12
  if backFn then
    button(0, 0, 44, 38, "<", backFn)
    tx = 54
  end
  if title and sub then
    text(tx, 2, title, C.white)
    text(tx, 21, sub, SMLSIZE + C.text)
  elseif title then
    text(tx, 9, title, C.white)
  end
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
  elseif bridge.ok and getTime() - bridge.firstRx > 250 then
    text(W / 2, y, T("oldFw1"), CENTER + C.white)
    text(W / 2, y + 26, T("oldFw2"), CENTER + SMLSIZE + C.text)
  else
    text(W / 2, y, T("noBridge1"), CENTER + C.white)
    text(W / 2, y + 26, T("noBridge2"), CENTER + SMLSIZE + C.text)
  end
end

local function linkInfo(sl)
  if sl.err then return C.danger, T("err") end
  if sl.link == 2 and sl.cal then return C.accent, T("calibrating") end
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

-- firmware screen: load the update module, Brick Connect pauses its own
-- communication until the module is closed again
local function openFw()
  local chunk = loadScript and loadScript(UPD_FILE)
  if not chunk then
    toastMsg(T("noModule"))
    return
  end
  fwFiles = scanFiles()
  queue = {}
  local make = chunk()          -- update.lua returns a function(ctx)
  fw = make({
    W = W, H = H, C = C, F = F, rect = rect, text = text, addBtn = addBtn, button = button,
    titleBar = titleBar, bottomBar = bottomBar,
    lang = function() return lang end,
    FRAME = FRAME, ADDR_MODULE = ADDR_MODULE, ADDR_RADIO = ADDR_RADIO, FW_DIR = FW_DIR,
    bridge = { ok = bridge.ok, fw = bridge.fw, chip = bridge.chip, ota = bridge.ota },
    files = fwFiles, scanFiles = scanFiles, verNum = verNum, chipTxt = chipTxt, cstr = cstr,
  })
  screen = "fw"
end

local function closeFw()
  local wasUpdated = fw.updated()
  fw = nil
  collectgarbage()
  fwFiles = scanFiles()
  screen = "main"
  page = 0
  -- read everything again (the bridge may have restarted with a new firmware)
  queue = {}
  bridge.ok = false
  bridge.proto = nil
  bridge.fw = nil
  lastInfo = 0
  lastStatus = 0
  libVer = -2
  if wasUpdated and model and model.getModule then
    -- the restarted bridge needs the receiver number of this model again
    local m = model.getModule(0)
    if m and m.modelId ~= nil then
      local n = m.modelId
      rxPush = { ADDR_MODULE, ADDR_RADIO, 0x10, 0x05, n,
                 crc8BA({ 0x32, ADDR_MODULE, ADDR_RADIO, 0x10, 0x05, n }) }
    end
  end
end

-- Handy-Display: optional module of the bridge (2.4+)
local function hasWeb()
  return bridgeReady() and (bridge.features or 0) % 2 == 1
end

local function openPhone()
  web = nil
  lastWeb = 0
  screen = "phone"
end

local function drawPhone()
  titleBar(T("phoneTitle"), function() screen = "main"; page = 0 end, T("phoneSub"))
  local by = bottomBar()
  if not bridgeReady() then
    drawNoBridge(110)
    return
  end
  if not hasWeb() then
    text(W / 2, 100, T("phoneNeedFw"), CENTER + C.white)
    text(W / 2, 126, T("phoneNeedFw2"), CENTER + SMLSIZE + C.text)
    text(W / 2, 160, "Bridge: " .. (bridge.fw or "?"), CENTER + SMLSIZE + C.text)
    return
  end
  if not web then
    text(W / 2, 120, "...", CENTER + C.text)
    return
  end

  -- state
  local col, st = C.text, T("phStOff")
  if web.state == 1 then col, st = C.ok, T("phStOn")
  elseif web.state == 2 then col, st = C.accent, string.format(T("phStTimeout"), web.timeout)
  elseif web.state == 3 then col, st = C.danger, T("phStErr") end
  rect(6, 46, W - 12, 34, C.bar)
  rect(6, 46, 5, 34, col)
  text(20, 54, st, col)

  local y = 90
  if web.en and web.state == 1 then
    local rows = {
      { T("phWlan"), web.ssid },
      { T("phPw"), web.pw },
      { T("phAddr"), "http://192.168.4.1" },
      { T("phClients"), tostring(web.clients) },
    }
    for i = 1, #rows do
      text(20, y, rows[i][1], SMLSIZE + C.text)
      text(170, y - 2, rows[i][2], C.white)
      y = y + 26
    end
    text(20, y + 6, T("phHint1"), SMLSIZE + C.text)
    text(20, y + 24, T("phHint2"), SMLSIZE + C.text)
  else
    if web.en and web.state == 2 then
      text(20, y, T("phWlan") .. ": " .. web.ssid, SMLSIZE + C.text)
      text(20, y + 26, T("phTimeoutHint"), SMLSIZE + C.text)
    else
      text(20, y, T("phOffHint1"), SMLSIZE + C.text)
      text(20, y + 18, T("phOffHint2"), SMLSIZE + C.text)
    end
  end

  -- switch
  local label, style, on = T("phOn"), "primary", 1
  if web.en and (web.state == 2 or web.state == 3) then
    label = T("phRestart")
  elseif web.en then
    label, style, on = T("phOff"), "danger", 0
  end
  button(6, by + 7, W - 12, 40, label, function()
    send(0x31, { on })
    web.en = (on == 1)
  end, style)
  drawToast(by - 34)
end

local function drawMain()
  titleBar(nil)
  text(12, 2, APP_NAME, C.white)
  text(12, 21, VERSION .. "  ·  " .. string.format(T("receiver"), bridge.model), SMLSIZE + C.text)

  -- language switch (as in PortFinder)
  button(176, 6, 46, 26, string.upper(lang), function()
    lang = (lang == "de") and "en" or "de"
    saveCfg()
  end, nil, true)

  -- bridge firmware (highlighted when the SD card has a newer one)
  local avail = bridgeReady() and updateAvail()
  button(228, 6, 84, 26, avail and T("fwNew") or T("fwBtn"), openFw,
         avail and "primary" or nil, true)

  -- optional Handy-Display module (bridge 2.4+)
  button(318, 6, 84, 26, T("phoneBtn"), openPhone, (not bridgeReady()) and "off" or nil, true)

  local by = bottomBar()
  local nslots = 0
  if not bridgeReady() then
    drawNoBridge(110)
  else
    local slots = bridge.slots
    nslots = bridge.nslots
    if nslots == 0 then
      text(W / 2, 80, T("empty1"), CENTER + C.white)
      text(W / 2, 106, T("empty2"), CENTER + SMLSIZE + C.text)
      text(W / 2, 150, T("empty3"), CENTER + SMLSIZE + C.text)
      text(W / 2, 168, T("empty4"), CENTER + SMLSIZE + C.text)
    end
    local pages = math.max(1, math.ceil(nslots / PER_PAGE))
    if page >= pages then page = pages - 1 end
    local y = 44
    for s = page * PER_PAGE + 1, math.min(nslots, page * PER_PAGE + PER_PAGE) do
      local sl = slots[s]
      if sl then
        local ch = 48
        local col, state = linkInfo(sl)
        rect(6, y, W - 12, ch - 4, C.bar)
        rect(6, y, 5, ch - 4, col)
        text(20, y + 3, devName(sl.lib), C.white)
        local info = typeTxt(sl.type) .. "  ·  CH" .. sl.first .. "-" .. (sl.first + sl.count - 1)
        if sl.link == 2 then
          local b = battTxt(sl)
          if b then info = info .. "  ·  " .. b end
          if sl.amp > 0 then info = info .. "  ·  " .. string.format("%.1f A", sl.amp) end
        end
        text(20, y + 24, info, SMLSIZE + C.text)
        text(W - 46, y + 5, state, RIGHT + SMLSIZE + col)
        if sl.link == 2 then rssiBars(W - 38, y + 3, sl.rssi) end
        local libIdx = sl.lib
        addBtn(6, y, W - 12, ch - 4, function() openDetail(libIdx) end)
        y = y + ch
      end
    end
    pager(nslots, PER_PAGE, by - 30)
  end

  local bw = (W - 18) / 2
  button(6, by + 7, bw, 40, T("add"), startScan,
         (bridgeReady() and nslots < SLOTS_MAX) and "primary" or "off")
  button(12 + bw, by + 7, bw, 40, T("all"), function()
    screen = "lib"
    page = 0
  end, bridgeReady() and "normal" or "off")
  drawToast(by - 62)
end

local function drawScan()
  titleBar(T("scanTitle"), function() screen = "main"; page = 0 end)
  local by = bottomBar()
  if not bridgeReady() then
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
      local nm = e.lib and devName(e.lib) or ((e.name ~= "" and e.name) or typeTxt(e.type))
      text(16, y + 3, nm, C.white)
      local tag
      if e.lib then
        local le = lib[e.lib]
        tag = (le and le.slot) and T("inModel") or T("known")
      else
        tag = T("new")
      end
      text(16, y + 23, typeTxt(e.type) .. "  ·  " .. e.rssi .. " dBm  ·  " .. tag,
           SMLSIZE + C.text)
      rssiBars(W - 90, y + 12, e.rssi)
      button(W - 60, y + 5, 48, 32, "+", nil, "primary")
      local si = e.i
      addBtn(6, y, W - 12, 42, function()
        send(0x05, { si })
        screen = "main"
        page = 0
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
  if not bridgeReady() then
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
    text(16, y + 23, typeTxt(e.type) .. "  ·  " .. T("power") .. " " .. powerTxt(e),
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
  for s = 1, bridge.nslots do
    local sl = bridge.slots[s]
    if sl and sl.lib == idx then return s, sl end
  end
  return nil
end

local function drawDetail()
  local e = lib[detailIdx]
  titleBar(e and e.used and (e.name .. "  ·  " .. typeTxt(e.type)) or "?",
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
    if sl.link == 2 then
      local b = battTxt(sl)
      if b then st = st .. "  ·  " .. b end
    end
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
  button(x2, y, bw, bh, T("identify"), function() send(0x0C, { idx }) end,
         (sl and sl.link == 2 and canBlink(e.type)) and "normal" or "off")
  y = y + bh + gap

  button(x1, y, bw, bh, T("power") .. ": " .. powerTxt(e), function()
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
         (s and s < bridge.nslots) and "normal" or "off", true)
  if hasPorts(e.type) then
    button(x2, y, hw, bh, T("ports"), function()
      portInfo = nil
      lastPorts = 0
      screen = "ports"
    end, "primary", true)
    button(x2 + hw + gap, y, hw, bh, T("forget"), function() screen = "confirm" end, "danger", true)
  else
    button(x2, y, bw, bh, T("forget"), function() screen = "confirm" end, "danger")
  end

  local by = bottomBar()
  text(W / 2, by + 18, T("orderHint"), CENTER + SMLSIZE + C.text)
  drawToast(by - 30)
end

-- LEGO hubs: attached motors and the mode of every port
local MODE_KEYS = { [0] = "modePower", "modeServo", "modeServo90" }
local SV_KEYS = { [1] = "svCal", [2] = "svOk", [3] = "svFail", [4] = "svNoEnc" }

local function drawPorts()
  local e = lib[detailIdx]
  titleBar((e and e.name or "?") .. "  ·  " .. T("portsTitle"), function() screen = "detail" end)
  if not e or not e.used then
    text(W / 2, 110, T("gone"), CENTER + C.white)
    return
  end
  local idx = e.idx
  local p = (portInfo and portInfo.idx == idx) and portInfo or nil
  local conn = p and p.conn
  local _, sl = slotOf(idx)
  local n = (e.type == 23) and 3 or ((e.type == 21) and 2 or ((e.type == 3) and 6 or 4))
  local bw3 = (e.type == 3)

  local y = 44
  local rh = (n > 4) and 36 or 46
  if not conn then
    if n > 4 then
      text(W - 60, 9, T("notConn"), RIGHT + SMLSIZE + C.accent)
    else
      text(W / 2, y + 2, T("notConn"), CENTER + SMLSIZE + C.accent)
      y = y + 22
    end
  end
  for k = 1, n do
    rect(6, y, W - 12, rh - 4, C.bar)
    local io = p and p.io[k] or 0
    local first = sl and sl.first or nil
    local chTxt = first and ("CH" .. (first + k - 1)) or ""
    if e.type == 23 then
      local lbl = ({ T("duploMotor"), T("duploLight"), T("duploSound") })[k]
      text(16, y + 11, chTxt, SMLSIZE + C.accent)
      text(70, y + 11, lbl, C.white)
    elseif bw3 and k > 4 then
      text(16, y + 3, tostring(k), MIDSIZE + C.white)
      text(46, y + 3, chTxt, SMLSIZE + C.accent)
      text(46, y + 19, T("pfPort"), SMLSIZE + C.text)
    else
      text(16, y + (n > 4 and 0 or 3), bw3 and tostring(k) or PORT_LETTERS[k], MIDSIZE + C.white)
      text(46, y + 3, chTxt, SMLSIZE + C.accent)
      local dev
      if not conn then dev = "-"
      elseif io == 0 then dev = T("nothing")
      else
        dev = IO_NAMES[io] or string.format("0x%02X", io)
        if ANGULAR[io] then dev = dev .. " " .. T("angular") end
      end
      text(46, y + (n > 4 and 18 or 21), dev, SMLSIZE + C.text)

      local mode = e.pmode[k] or 0
      local sv = p and p.sv[k] or 0
      if mode ~= 0 and conn and SV_KEYS[sv] then
        local c = (sv == 2) and C.ok or ((sv == 1) and C.accent or C.danger)
        text(W - 168, y + (n > 4 and 9 or 13), T(SV_KEYS[sv]), RIGHT + SMLSIZE + c)
      end
      -- mode: only for motors with encoder (or while nothing is known)
      local canServo = (not conn) or io == 0 or TACHO[io]
      local style = nil
      if mode ~= 0 then style = "on" elseif not canServo then style = "off" end
      local kk = k
      button(W - 160, y + 4, 148, rh - 12, T(MODE_KEYS[mode] or "modePower"), function()
        local m = ((e.pmode[kk] or 0) + 1) % 3
        e.pmode[kk] = m
        send(0x0D, { idx, kk - 1, m })
      end, style, true)
    end
    y = y + rh
  end

  local by = bottomBar()
  if e.type ~= 23 then
    text(12, by + 6, T("servoHint1"), SMLSIZE + C.text)
    text(12, by + 26, T("servoHint2"), SMLSIZE + C.text)
    button(W - 170, by + 7, 164, 40, T("recal"), function()
      send(0x0E, { idx })
      toastMsg(T("recalDone"))
    end, conn and "primary" or "off", true)
  end
  drawToast(by - 30)
end

local function drawConfirm()
  local e = lib[detailIdx]
  titleBar(T("forgetTitle"), function() screen = "detail" end)
  local nm = e and e.name or "?"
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

local function drawRxNum()
  titleBar(T("rxTitle"))
  local who = rx.other or "?"
  if rx.count > 1 then who = string.format(T("rxMore"), who, rx.count - 1) end
  text(W / 2, 62, string.format(T("rxQ1"), rx.cur, who), CENTER + C.white)
  text(W / 2, 94, T("rxQ2"), CENTER + SMLSIZE + C.text)
  if rx.free then
    text(W / 2, 116, string.format(T("rxQ3"), rx.free), CENTER + SMLSIZE + C.text)
  else
    text(W / 2, 116, T("rxFull"), CENTER + SMLSIZE + C.danger)
  end
  local bw = (W - 18) / 2
  button(6, 170, bw, 46, T("rxKeep"), function() screen = "main" end)
  if rx.free then
    local n = rx.free
    button(12 + bw, 170, bw, 46, string.format(T("rxTake"), n), function()
      setRxNum(n)
      toastMsg(string.format(T("rxSet"), n))
      screen = "main"
      page = 0
    end, "primary")
  end
end

---------------------------------------------------------------------
-- Tool functions
---------------------------------------------------------------------
local function init()
  W, H = LCD_W, LCD_H
  -- same palette as PortFinder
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
  fwFiles = scanFiles()
  send(0x0F)
  if crsfActive() then checkRxNum() end
end

local function run(event, touchState)
  if event == EVT_VIRTUAL_EXIT and screen ~= "fw" then
    if screen == "main" then exitReq = true
    elseif screen == "kbd" or screen == "confirm" or screen == "ports" then screen = "detail"
    else screen = "main"; page = 0 end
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

  if screen == "fw" then
    -- the update module talks to the bridge alone and handles EXIT itself
    buttons = {}
    lcd.clear(C.bg)
    if fw.run(event) == "close" then
      closeFw()
    else
      return 0
    end
  end

  comm()

  buttons = {}
  lcd.clear(C.bg)
  if screen == "main" then drawMain()
  elseif screen == "scan" then drawScan()
  elseif screen == "lib" then drawLib()
  elseif screen == "detail" then drawDetail()
  elseif screen == "ports" then drawPorts()
  elseif screen == "kbd" then drawKbd()
  elseif screen == "confirm" then drawConfirm()
  elseif screen == "rxnum" then drawRxNum()
  elseif screen == "phone" then drawPhone()
  end
  return 0
end

return { init = init, run = run }
