-- Brick Connect - firmware update of the MC Brick Bridge (module)
-- Loaded by /SCRIPTS/TOOLS/BrickConnect.lua only while the firmware screen
-- is open, and freed again afterwards (keeps Brick Connect small in memory).
-- Updates the bridge from the SD card over the internal CRSF module port.
-- Needs MC Brick Bridge 2.3 or newer on the bridge (the first 2.3 has to be
-- flashed once over USB).
--
-- Firmware files: /BRICKBRIDGE/*-ota.bin (the "-ota" image of the bridge build)
-- Never copy them to /FIRMWARE: those files are for the radio itself.
--
-- by MisterCreators Custom MOCs - mistercreator.de
--
-- Install: /SCRIPTS/TOOLS/BrickConnect/update.lua
-- (a folder without main.lua does not show up in the Tools menu)

return function(ctx)

local FRAME       = ctx.FRAME
local ADDR_MODULE = ctx.ADDR_MODULE
local ADDR_RADIO  = ctx.ADDR_RADIO
local FW_DIR      = ctx.FW_DIR
local CHUNK       = 52        -- data bytes per frame (EdgeTX limit: 60 byte payload)
local WINDOW      = 3600      -- bytes in flight before the bridge has to confirm them
local PER_PAGE    = 4

local W, H, C = ctx.W, ctx.H, ctx.C
local F, rect, text = ctx.F, ctx.rect, ctx.text
local addBtn, button, bottomBar = ctx.addBtn, ctx.button, ctx.bottomBar
local verNum, chipTxt = ctx.verNum, ctx.chipTxt

---------------------------------------------------------------------
-- Texts
---------------------------------------------------------------------
local TXT = {
  de = {
    fwTitle = "Bridge-Firmware",
    bridge = "Bridge", noRf1 = "Internes HF ist in diesem Modell nicht aktiv.",
    noRf2 = "Modell > Internes HF > CRSF einschalten.",
    noBridge1 = "Keine Antwort von der MC Brick Bridge.",
    noBridge2 = "Ist die Bridge angeschlossen und eingeschaltet?",
    oldFw1 = "Die Bridge hat eine Firmware ohne Update-Funktion.",
    oldFw2 = "Einmal MC Brick Bridge 2.3 per USB flashen.",
    files = "Firmware auf der SD-Karte (%s)",
    noFiles1 = "Keine Firmware gefunden.",
    noFiles2 = "Die Datei  ...-ota.bin  nach  %s  kopieren.",
    wrongChip = "falscher Chip", notOta = "keine OTA-Datei", same = "installiert",
    newer = "neuer", older = "älter",
    confirmTitle = "Firmware aktualisieren?",
    from = "Bridge:  %s", to = "Neu:  %s",
    warn1 = "Alle Geräte werden getrennt, die Motoren stoppen.",
    warn2 = "Funke und Bridge während des Updates nicht ausschalten.",
    warn3 = "Bei einem Fehler bleibt die alte Firmware erhalten.",
    start = "Update starten", cancel = "Abbrechen",
    preparing = "Bridge wird vorbereitet ...", sending = "Übertragung läuft",
    checking = "Firmware wird geprüft ...", restarting = "Bridge startet neu ...",
    speed = "%d kB von %d kB  ·  %.1f kB/s  ·  noch ca. %s",
    doneTitle = "Update fertig", doneVer = "Die Bridge läuft jetzt mit %s.",
    rolledBack = "Die Bridge läuft wieder mit %s.",
    rolledBack2 = "Die neue Firmware ist nicht gestartet und wurde verworfen.",
    noReturn1 = "Die Bridge meldet sich nicht zurück.",
    noReturn2 = "Bridge einmal aus- und einschalten (Modell neu laden).",
    errTitle = "Update fehlgeschlagen", errKeep = "Die alte Firmware läuft weiter.",
    aborted = "Update abgebrochen",
    e1 = "Die Datei ist zu groß oder zu klein.", e2 = "Die Datei ist für einen anderen Chip.",
    e3 = "Die Datei ist keine Bridge-Firmware.", e4 = "Schreiben in den Speicher fehlgeschlagen.",
    e5 = "Die Firmware ist beschädigt angekommen.", e6 = "Zeitüberschreitung bei der Übertragung.",
    e7 = "Das Update wurde abgebrochen.", e8 = "Die Bridge war nicht bereit.",
    eRead = "Die Datei kann nicht gelesen werden.", eSilent = "Keine Antwort von der Bridge.",
    eBusy = "Die Bridge hat das Update nicht angenommen.",
    ok = "OK",
  },
  en = {
    fwTitle = "Bridge firmware",
    bridge = "Bridge", noRf1 = "The internal RF module is off in this model.",
    noRf2 = "Model > Internal RF > CRSF.",
    noBridge1 = "No answer from the MC Brick Bridge.",
    noBridge2 = "Is the bridge connected and powered?",
    oldFw1 = "The bridge firmware has no update function yet.",
    oldFw2 = "Flash MC Brick Bridge 2.3 over USB once.",
    files = "Firmware on the SD card (%s)",
    noFiles1 = "No firmware found.",
    noFiles2 = "Copy the file  ...-ota.bin  to  %s.",
    wrongChip = "wrong chip", notOta = "not an OTA file", same = "installed",
    newer = "newer", older = "older",
    confirmTitle = "Update the firmware?",
    from = "Bridge:  %s", to = "New:  %s",
    warn1 = "All devices are disconnected, the motors stop.",
    warn2 = "Do not switch off the radio or the bridge during the update.",
    warn3 = "If anything fails, the old firmware stays.",
    start = "Start update", cancel = "Cancel",
    preparing = "Preparing the bridge ...", sending = "Sending",
    checking = "Checking the firmware ...", restarting = "Bridge restarts ...",
    speed = "%d kB of %d kB  ·  %.1f kB/s  ·  about %s left",
    doneTitle = "Update done", doneVer = "The bridge now runs %s.",
    rolledBack = "The bridge runs %s again.",
    rolledBack2 = "The new firmware did not start and was dropped.",
    noReturn1 = "The bridge does not answer any more.",
    noReturn2 = "Switch the bridge off and on (reload the model).",
    errTitle = "Update failed", errKeep = "The old firmware keeps running.",
    aborted = "Update cancelled",
    e1 = "The file is too big or too small.", e2 = "The file is for another chip.",
    e3 = "The file is not a bridge firmware.", e4 = "Writing to the flash failed.",
    e5 = "The firmware arrived damaged.", e6 = "Timeout during the transfer.",
    e7 = "The update was cancelled.", e8 = "The bridge was not ready.",
    eRead = "The file can't be read.", eSilent = "No answer from the bridge.",
    eBusy = "The bridge did not accept the update.",
    ok = "OK",
  },
}

---------------------------------------------------------------------
-- State
---------------------------------------------------------------------
local screen = "main"     -- main | confirm | run | result
local page = 0
local closeReq = false
local updated = false     -- an update ran (the bridge restarted)

-- start values come from Brick Connect, so the screen is filled at once
local bridge = { ok = ctx.bridge.ok, lastRx = getTime(), ver = nil, chip = ctx.bridge.chip,
                 ota = ctx.bridge.ota, max = 0, infoAt = 0, fwAt = 0 }
if bridge.ota == false then bridge.ver = ctx.bridge.fw end
local files = ctx.files
local sel                  -- selected file entry

local up = {}
local result = {}

local function T(k) return TXT[ctx.lang()][k] or k end
local function errTxt(n) return TXT[ctx.lang()]["e" .. (n or 0)] or T("eBusy") end

local function u32(d, i)
  return (d[i] or 0) + (d[i + 1] or 0) * 256 + (d[i + 2] or 0) * 65536 + (d[i + 3] or 0) * 16777216
end

local function s8(b)
  if b and b > 127 then return b - 256 end
  return b or 0
end

local function timeTxt(s)
  s = math.max(0, math.floor(s + 0.5))
  if s >= 60 then return string.format("%d:%02d min", math.floor(s / 60), s % 60) end
  return s .. " s"
end

---------------------------------------------------------------------
-- Bridge communication (Brick Connect pauses its own while this runs)
---------------------------------------------------------------------
local function push(cmd, args)
  local data = { ADDR_MODULE, ADDR_RADIO, cmd }
  if args then
    for i = 1, #args do data[#data + 1] = args[i] end
  end
  return crossfireTelemetryPush(FRAME, data) == true
end

local function le32(v)
  v = math.floor(v)
  return { v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256 }
end

local function handleFrame(d)
  if d[1] ~= ADDR_RADIO or d[2] ~= ADDR_MODULE then return end
  local cmd = d[3] - 0x80
  bridge.ok = true
  bridge.lastRx = getTime()

  if cmd == 0x0F then
    bridge.chip = d[11]
    bridge.ota = (d[12] == 1)
    bridge.infoRx = getTime()
    if not bridge.ota then bridge.ver = string.format("%d.%d.%d", d[4] or 0, d[5] or 0, d[6] or 0) end
  elseif cmd == 0x12 then
    bridge.chip = (d[5] or 0) + (d[6] or 0) * 256
    bridge.max = u32(d, 7)
    bridge.slot = d[11]
    bridge.ver = ctx.cstr(d, 12)
    bridge.fwRx = getTime()
  elseif cmd == 0x20 then
    up.beginRc = s8(d[4])
  elseif cmd == 0x22 then
    up.st = d[4]
    up.err = d[5]
    local exp = u32(d, 6)
    if exp ~= up.ack then
      up.ack = exp
      up.ackAt = getTime()
    end
    up.stAt = getTime()
  elseif cmd == 0x23 then
    up.endRc = s8(d[4])
  end
  -- all other answers (STATUS of Brick Connect etc.) are dropped here
end

local function receive()
  for _ = 1, 30 do
    local cmd, data = crossfireTelemetryPop()
    if cmd == nil then break end
    if cmd == FRAME and data then handleFrame(data) end
  end
  if bridge.ok and getTime() - bridge.lastRx > 300 then bridge.ok = false end
end

local function crsfActive()
  return crossfireTelemetryPush() ~= nil
end

-- version / chip of the bridge (main screen)
local function pollInfo()
  local t = getTime()
  if t - bridge.infoAt > 100 then
    if push(0x0F) then bridge.infoAt = t end
  elseif bridge.ota and t - bridge.fwAt > 100 then
    if push(0x12) then bridge.fwAt = t end
  end
end

---------------------------------------------------------------------
-- Update run
---------------------------------------------------------------------
local function fail(msg)
  if up.f then io.close(up.f); up.f = nil end
  result = { ok = false, title = T("errTitle"), l1 = msg, l2 = T("errKeep") }
  screen = "result"
end

local function startUpdate()
  local f = sel.size > 0 and io.open(sel.path, "r")
  if not f then
    fail(T("eRead"))
    return
  end
  up = {
    f = f, size = sel.size, off = 0, ack = 0, ackAt = getTime(), phase = "begin",
    t0 = getTime(), stAt = getTime(), reqAt = 0, oldVer = bridge.ver, newVer = sel.ver,
    lastPush = getTime(),
  }
  screen = "run"
end

local function abortUpdate()
  for _ = 1, 3 do if push(0x24) then break end end
  if up.f then io.close(up.f); up.f = nil end
end

local function seekTo(o)
  -- rewind/jump in the file (io.seek returns 0 when ok)
  if io.seek and io.seek(up.f, o) == 0 then
    up.off = o
    return true
  end
  io.close(up.f)
  up.f = io.open(sel.path, "r")
  if not up.f then return false end
  local skip = o
  while skip > 0 do
    local n = math.min(skip, 512)
    local s = io.read(up.f, n)
    if not s or #s == 0 then return false end
    skip = skip - #s
  end
  up.off = o
  return true
end

local function sendData()
  -- as many chunks as the link takes in this cycle (one per mixer frame)
  local t0 = getTime()
  local sent = 0
  local tries = 0
  while up.off < up.size and up.off < up.ack + WINDOW and sent < 24 and tries < 6000 do
    tries = tries + 1
    if crossfireTelemetryPush() then
      local n = math.min(CHUNK, up.size - up.off)
      local s = io.read(up.f, n)
      if not s or #s ~= n then
        fail(T("eRead"))
        return
      end
      local o = up.off
      local data = { ADDR_MODULE, ADDR_RADIO, 0x21, o % 256, math.floor(o / 256) % 256,
                     math.floor(o / 65536) % 256 }
      local b = { string.byte(s, 1, n) }
      for i = 1, n do data[6 + i] = b[i] end
      if crossfireTelemetryPush(FRAME, data) then
        up.off = o + n
        sent = sent + 1
        up.lastPush = getTime()
      else
        seekTo(o)   -- not taken: read the same part again next time
      end
    end
    if getTime() - t0 >= 4 then break end
  end
end

local function runUpdate()
  local t = getTime()
  local ph = up.phase

  -- no answer at all for 6 s
  if ph ~= "reboot" and t - up.stAt > 600 then
    abortUpdate()
    fail(T("eSilent"))
    return
  end

  if ph == "begin" then
    if push(0x20, le32(up.size)) then
      up.phase = "waitBegin"
      up.reqAt = t
      up.stAt = t
    end

  elseif ph == "waitBegin" then
    if up.beginRc ~= nil then
      if up.beginRc < 0 then
        fail(errTxt(-up.beginRc))
        return
      end
      up.phase = "starting"
    elseif t - up.reqAt > 200 then
      up.phase = "begin"      -- ask again
    end

  elseif ph == "starting" or ph == "send" or ph == "finish" then
    -- status every 0.1 s (also the confirmation of the received data)
    if t - up.reqAt > 10 then
      if push(0x22) then up.reqAt = t end
    end
    if up.st == 5 then
      fail(errTxt(up.err))
      return
    end

    if ph == "starting" then
      if up.st == 2 then
        up.phase = "send"
        up.tSend = t
        up.ack = 0
        up.ackAt = t
      end
    elseif ph == "send" then
      if up.ack >= up.size then
        up.phase = "finish"
        up.endAt = 0
      else
        -- no progress for 0.4 s: the bridge missed a chunk, go back to its position
        if up.off > up.ack and t - up.ackAt > 40 then
          if not seekTo(up.ack) then fail(T("eRead")); return end
          up.ackAt = t
        end
        sendData()
      end
    elseif ph == "finish" then
      if up.st == 4 then
        if up.f then io.close(up.f); up.f = nil end
        up.phase = "reboot"
        up.rebootAt = t
        updated = true
        bridge.ver = nil
        bridge.infoRx = nil
        bridge.fwRx = nil
      elseif up.endRc == nil or up.endRc < 0 then
        if t - (up.endAt or 0) > 100 and push(0x23) then
          up.endAt = t
          up.endRc = nil
        end
      end
    end

  elseif ph == "reboot" then
    -- wait until the bridge is back with its new version
    if t - up.rebootAt > 300 then
      if bridge.fwRx and bridge.fwRx > up.rebootAt + 250 and bridge.ver then
        if bridge.ver == up.newVer or verNum(bridge.ver) ~= verNum(up.oldVer) then
          result = { ok = true, title = T("doneTitle"), l1 = string.format(T("doneVer"), bridge.ver) }
        else
          result = { ok = false, title = T("errTitle"), l1 = string.format(T("rolledBack"), bridge.ver),
                     l2 = T("rolledBack2") }
        end
        screen = "result"
        return
      end
      if t - up.rebootAt > 3000 then
        result = { ok = false, title = T("errTitle"), l1 = T("noReturn1"), l2 = T("noReturn2") }
        screen = "result"
        return
      end
      local tt = getTime()
      if tt - bridge.infoAt > 50 then
        if push(0x0F) then bridge.infoAt = tt end
      elseif bridge.infoRx and bridge.infoRx > up.rebootAt + 250 and tt - bridge.fwAt > 50 then
        if push(0x12) then bridge.fwAt = tt end
      end
    end
  end
end

local function cancelRun()
  abortUpdate()
  result = { ok = false, title = T("aborted"), l1 = T("errKeep") }
  screen = "result"
end

---------------------------------------------------------------------
-- Screens
---------------------------------------------------------------------
local function bridgeLine()
  if bridge.ver then
    return T("bridge") .. " " .. bridge.ver .. "  ·  " .. chipTxt(bridge.chip)
  end
  return T("bridge") .. " ?"
end

local function drawMain()
  ctx.titleBar(T("fwTitle"), function() closeReq = true end, bridgeLine())
  local by = bottomBar()

  if not crsfActive() then
    text(W / 2, 100, T("noRf1"), CENTER + C.white)
    text(W / 2, 126, T("noRf2"), CENTER + SMLSIZE + C.text)
    return
  end
  if not bridge.ok then
    text(W / 2, 100, T("noBridge1"), CENTER + C.white)
    text(W / 2, 126, T("noBridge2"), CENTER + SMLSIZE + C.text)
    return
  end
  if bridge.ota == false then
    text(W / 2, 100, T("oldFw1"), CENTER + C.white)
    text(W / 2, 126, T("oldFw2"), CENTER + SMLSIZE + C.text)
    return
  end

  text(12, 46, string.format(T("files"), FW_DIR), SMLSIZE + C.text)
  if #files == 0 then
    text(W / 2, 110, T("noFiles1"), CENTER + C.white)
    text(W / 2, 136, string.format(T("noFiles2"), FW_DIR), CENTER + SMLSIZE + C.text)
  end

  local pages = math.max(1, math.ceil(#files / PER_PAGE))
  if page >= pages then page = pages - 1 end
  local y = 66
  for k = page * PER_PAGE + 1, math.min(#files, page * PER_PAGE + PER_PAGE) do
    local e = files[k]
    local usable = e.ok and bridge.chip ~= nil and e.chip == bridge.chip and bridge.ver ~= nil
    rect(6, y, W - 12, 42, C.bar)
    if usable then rect(6, y, 5, 42, C.accent) end
    text(16, y + 3, e.ok and ("MC Brick Bridge " .. e.ver) or e.name, usable and C.white or C.text)
    local info
    if not e.ok then info = e.name .. "  ·  " .. T("notOta")
    else
      info = chipTxt(e.chip) .. "  ·  " .. math.floor(e.size / 1024) .. " kB"
      if bridge.chip ~= nil and e.chip ~= bridge.chip then info = info .. "  ·  " .. T("wrongChip") end
    end
    text(16, y + 23, info, SMLSIZE + C.text)
    if usable then
      local tag, col = nil, C.text
      local a, b = verNum(e.ver), verNum(bridge.ver)
      if a == b then tag = T("same") elseif a > b then tag, col = T("newer"), C.ok else tag = T("older") end
      text(W - 16, y + 12, tag, RIGHT + SMLSIZE + col)
      local entry = e
      addBtn(6, y, W - 12, 42, function()
        sel = entry
        screen = "confirm"
      end)
    end
    y = y + 46
  end
  if pages > 1 then
    button(W / 2 - 110, by + 14, 60, 26, "<", function() page = (page - 1) % pages end, nil, true)
    text(W / 2, by + 20, (page + 1) .. " / " .. pages, CENTER + SMLSIZE + C.text)
    button(W / 2 + 50, by + 14, 60, 26, ">", function() page = (page + 1) % pages end, nil, true)
  end
end

local function drawConfirm()
  ctx.titleBar(T("confirmTitle"), function() screen = "main" end)
  text(20, 52, string.format(T("from"), bridge.ver or "?"), C.white)
  text(20, 78, string.format(T("to"), sel.ver) .. "  ·  " .. chipTxt(sel.chip) .. "  ·  " ..
       math.floor(sel.size / 1024) .. " kB", C.accent)
  text(20, 116, T("warn1"), SMLSIZE + C.text)
  text(20, 136, T("warn2"), SMLSIZE + C.text)
  text(20, 156, T("warn3"), SMLSIZE + C.text)
  local by = bottomBar()
  local bw = (W - 18) / 2
  button(6, by + 7, bw, 40, T("cancel"), function() screen = "main" end)
  button(12 + bw, by + 7, bw, 40, T("start"), startUpdate, "primary")
end

local function drawRun()
  ctx.titleBar(T("fwTitle"), nil, string.format(T("from"), up.oldVer or "?") .. "   >   " .. up.newVer)
  local ph = up.phase
  local done = (ph == "send" or ph == "finish" or ph == "reboot") and math.min(up.ack or 0, up.size) or 0
  if ph == "finish" or ph == "reboot" then done = up.size end
  local pct = up.size > 0 and done / up.size or 0

  local label
  if ph == "begin" or ph == "waitBegin" or ph == "starting" then label = T("preparing")
  elseif ph == "send" then label = T("sending") .. string.rep(".", math.floor(getTime() / 50) % 4)
  elseif ph == "finish" then label = T("checking")
  else label = T("restarting") end
  text(W / 2, 70, label, CENTER + MIDSIZE + C.white)

  local bx, bw, byy, bh = 30, W - 60, 120, 30
  rect(bx, byy, bw, bh, C.bar)
  rect(bx, byy, bw * pct, bh, C.accent)
  text(W / 2, byy + 6, math.floor(pct * 100) .. " %", CENTER + (pct > 0.5 and C.black or C.white))

  if ph == "send" and up.tSend then
    local secs = (getTime() - up.tSend) / 100
    local rate = secs > 0.5 and (done / 1024) / secs or 0
    local left = rate > 0 and ((up.size - done) / 1024) / rate or 0
    text(W / 2, 166, string.format(T("speed"), math.floor(done / 1024), math.floor(up.size / 1024), rate,
         timeTxt(left)), CENTER + SMLSIZE + C.text)
  end
  text(W / 2, 196, T("warn2"), CENTER + SMLSIZE + C.accent)

  local by = bottomBar()
  if ph ~= "finish" and ph ~= "reboot" then
    button(6, by + 7, W - 12, 40, T("cancel"), cancelRun, "danger")
  end
end

local function drawResult()
  ctx.titleBar(result.title)
  local col = result.ok and C.ok or C.danger
  rect(0, 38, 6, H - 92, col)
  text(W / 2, 90, result.l1 or "", CENTER + C.white)
  if result.l2 then text(W / 2, 118, result.l2, CENTER + SMLSIZE + C.text) end
  local by = bottomBar()
  button(6, by + 7, W - 12, 40, T("ok"), function()
    files = ctx.scanFiles()
    bridge.infoAt = 0
    bridge.fwAt = 0
    screen = "main"
  end, "primary")
end

---------------------------------------------------------------------
-- Interface for Brick Connect
---------------------------------------------------------------------
local M = {}

-- red X in the title bar: stop a running update before the tool closes
function M.onClose()
  if screen == "run" then abortUpdate() end
end

-- returns "close" when the user leaves the firmware screen
function M.run(event)
  if event == EVT_VIRTUAL_EXIT then
    if screen == "run" then cancelRun()
    elseif screen == "main" then closeReq = true
    else screen = "main" end
  end
  if closeReq then return "close" end

  receive()
  if screen == "run" then runUpdate()
  elseif screen ~= "result" then pollInfo() end

  if screen == "main" then drawMain()
  elseif screen == "confirm" then drawConfirm()
  elseif screen == "run" then drawRun()
  elseif screen == "result" then drawResult()
  end
  return nil
end

function M.updated() return updated end

-- the bridge state seen here, so Brick Connect can show it right away
function M.bridge() return bridge end

return M

end
