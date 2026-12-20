![Brick Connect](images/banner.png)

# Brick Connect

**Version 2.6** · EdgeTX Lua tool for the **MC Brick Bridge** · made for the Flysky Paladin PL18 EV (EdgeTX)

**Author:** MisterCreators Custom MOCs

Brick Connect lets you pair, name and assign **BuWizz 2.0 / 3.0**, **SBrick / SBrick Plus** and **LEGO Powered Up hubs** (Technic Hub, City Hub, BOOST Move Hub, DUPLO train) from your transmitter's touchscreen. Every model gets its own set of devices. When you switch models, the bridge connects the devices of that model and disconnects all others. You don't need an app or a phone.

![Main screen](images/main.png)

## How it works

```
EdgeTX mixer ──CRSF──► MC Brick Bridge (internal RF module) ──Bluetooth──► BuWizz / SBrick / LEGO hubs
```

The **MC Brick Bridge** is a small ESP32 board on the Bluetooth port of the Paladin EV. With a patched EdgeTX firmware, it works as the radio's internal RF module and uses the CRSF protocol. Brick Connect talks to the bridge through that module.

## Supported devices

| Device | Channels | Ports |
|--------|----------|-------|
| BuWizz 3.0 | 6 | 1–4 Powered Up (servo possible), 5–6 Power Functions |
| BuWizz 2.0 | 4 | outputs 1–4 |
| SBrick / SBrick Plus | 4 | A–D |
| LEGO Technic Hub (88012) | 4 | A–D |
| LEGO BOOST Move Hub (88006) | 4 | A, B (built-in motors), C, D |
| LEGO City Hub (88009) | 2 | A, B |
| LEGO DUPLO train | 3 | motor, light, sound |

## Features

- **Up to 8 devices per model**, mixed as you like, up to 16 channels in total. For example 8 City Hubs, or 2× BuWizz 3.0 + 1 Technic Hub.
- **One set per model.** The model's receiver number selects which devices are connected.
- **Automatic channels.** Channels CH1–16 are assigned in list order.
- **Your own names.** Use "Crane" or "Tracks" instead of a Bluetooth address. The bridge remembers up to 100 devices.
- **Servo steering on LEGO hubs and the BuWizz 3.0.** Every port with an encoder motor (Technic L/XL, angular motors, BOOST motors) can be switched from *Power* to *Servo*: the motor finds both end stops when the hub connects, and the stick then moves the steering between them. *Servo 90* turns ±90° without end stops (turret, wheel).
- **Connect and disconnect** a single device without removing it from the model.
- **Power** (Slow / Normal / Fast / Ludicrous on BuWizz, 40–100 % on the others) and **stop mode** (brake / coast) for each device.
- **Blink** makes a BuWizz 3.0 or the light of a LEGO hub flash, so you can see which one it is. When connected, LEGO hubs and the BuWizz 3.0 light up in orange.
- **Live status** for each device: connected, battery, current and signal strength.
- **Firmware update of the bridge** straight from the radio (bridge 2.3 or newer). The **Firmware** button turns into a yellow **Update!** when the SD card holds a newer firmware for your bridge. This replaces the separate *BrickBridge Updater* tool.
- **English and German.** Switch the language with one tap. Your choice is saved.
- Same look and controls as **PortFinder**. Its setup **Brick Bridge** shows the devices of the model with their names, so you can test and assign every port directly.

## Requirements

- Flysky Paladin PL18 EV with **EdgeTX** and the **internal CRSF patch** (internal RF module on the Bluetooth port)
- **MC Brick Bridge 2.2** connected to the Bluetooth port (with bridge firmware 1.x the tool asks you to update)
- For the firmware update from the radio: **MC Brick Bridge 2.3** or newer. The first 2.3 has to be flashed once over USB, because 2.3 changes the flash layout (two app slots).
- In the model: **Model → Internal RF → CRSF** switched on

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. Connect your transmitter to your computer via USB and choose **USB Storage (SD)**.
3. Copy these files to the SD card of the radio:

   | File | Copy to |
   |---|---|
   | `SCRIPTS/TOOLS/BrickConnect.lua` | `/SCRIPTS/TOOLS/` |
   | `SCRIPTS/TOOLS/BrickConnect/update.lua` | `/SCRIPTS/TOOLS/BrickConnect/` (create the folder) |
   | `BRICKBRIDGE/mc-brick-bridge-<version>-<chip>-ota.bin` | `/BRICKBRIDGE/` (create the folder) |

   If you used the *BrickBridge Updater* before, delete `/SCRIPTS/TOOLS/BrickBridgeUpdater.lua`. It is now part of Brick Connect.
   If you used BuWizz Connect before, delete `/SCRIPTS/TOOLS/BuWizzConnect.lua` (and `BuWizzConnect.cfg`).

   Do **not** put bridge firmware into `/FIRMWARE`. That folder is for the radio's own firmware, and the EdgeTX bootloader would offer to flash it onto the radio.
4. Eject the transmitter safely.
5. Open the **Tools** menu on the transmitter. **Brick Connect** is now listed there.

The tool creates a small settings file, `/SCRIPTS/TOOLS/BrickConnect.cfg`, which stores the language.

## How to use

### 1. Give every model its own receiver number

Go to **Model → Internal RF → Receiver** and set a number from 0 to 63 that no other model uses. The bridge stores the device list under this number. Models with the same number share the same devices.

Brick Connect checks this when it starts: it reads the receiver number of the internal module from all model files in `/MODELS` on the SD card. If another model already uses the number of the current model, it shows which model that is and offers the next free number (*Use no. X*). With the new number the model gets its own, empty device list, so you add its devices again. *Keep* leaves everything as it is. The check covers all models on the SD card, also models that don't use the bridge.

### 2. Add a device

![Search](images/scan.png)

- Switch the device on. It must **not** be connected to an app. LEGO hubs: press the button, the light blinks while the hub is waiting for a connection.
- Tap **+ Device**. The search takes about 5 seconds.
- Tap a result to add it to the current model. New devices get names like "BuWizz 1", "SBrick 1" or "Technic Hub 1".

You can also use the **Bind** button under Model → Internal RF. It adds the device with the strongest signal.

### 3. Rename and set up

![Details](images/detail.png)

Tap a device on the main screen to open its details:

| Button | Function |
|--------|----------|
| **Rename** | Opens the keyboard (max. 16 characters) |
| **Add to model / Remove from model** | Adds the device to the current model or removes it |
| **Connect / Disconnect** | Disconnects the device for now. It stays in the model and keeps its channels |
| **Blink** | Flashes the LEDs of a BuWizz 3.0 or the light of a LEGO hub for 4 seconds |
| **Power** | BuWizz: Slow, Normal, Fast, Ludicrous · SBrick and LEGO: 40, 65, 85 or 100 % |
| **Stop** | Brake or coast when the stick is centered or the signal is lost |
| **Move up / Move down** | Changes the order, and with it the channel blocks |
| **Ports** | LEGO hubs and BuWizz 3.0: attached motors and the mode of every port |
| **Forget** | Removes the device from all models (asks first) |

![Keyboard](images/keyboard.png)

### 4. Ports of a LEGO hub or BuWizz 3.0 (servo steering)

<p>
  <img src="images/ports.png" alt="Ports of a Technic Hub" width="49%">
  <img src="images/ports_buwizz3.png" alt="Ports of a BuWizz 3.0" width="49%">
</p>

On the **BuWizz 3.0**, ports 1–4 (Powered Up) have the same modes, and the BuWizz holds the servo position itself. Ports 5–6 (Power Functions) always run as power. Every port starts as **Power**, so motors keep working as before until you change a port.

The ports screen shows what is plugged into each port of the hub. Tap the button on the right to change the mode:

| Mode | What the stick does |
|------|---------------------|
| **Power** | Motor speed, like a BuWizz port. Also used for lights and motors without encoder |
| **Servo** | Steering. When the hub connects, the motor runs slowly to both end stops, and the middle becomes the centre. The stick moves between the end stops |
| **Servo 90** | Angle ±90°, no end stops needed. Angular motors use their zero mark as centre, other motors the position they had when the hub connected |

**Calibrate again** finds the end stops of all servo ports again, for example after you changed the steering. If a motor finds no end stops, the port shows a red message and drives like a power port.

**DUPLO train:** channel 1 drives the train, channel 2 switches the light (stick up = white, down = red), channel 3 plays a sound (up = horn, down = steam).

### 5. All devices

![All devices](images/all.png)

**All devices** lists every device the bridge knows. A yellow bar marks the ones in the current model. Tap one to open its details, for example to add it to this model.

### 6. Update the bridge firmware

Tap **Firmware** in the title bar (it shows **Update!** in yellow when a newer firmware for your bridge is on the SD card).

1. The title shows the bridge version and chip (ESP32 / ESP32-S3).
2. All firmware files in `/BRICKBRIDGE` are listed with version and chip. Files for the wrong chip and files that are not an OTA image (e.g. the `-neu.bin` for USB) can't be selected.
3. Tap a firmware, check the versions, **Start update**.
4. Progress, speed and remaining time are shown. **Cancel**, the **<** key or the red **X** stops the update; the old firmware keeps running.
5. At the end the bridge checks the image, restarts, and the tool shows the new version. **<** takes you back to the device list.

During the update all devices are disconnected and the motors stop. The update code is only loaded while this screen is open, so Brick Connect needs no more memory than before in normal use.

**Safety:**

- The running firmware is never overwritten. The new one goes into the second app slot and is only activated after the bridge has verified it (ESP-IDF checksum + SHA-256).
- Lost frames are detected (the bridge only takes chunks in order and reports its position; the tool goes back if needed).
- Rollback: a new firmware that crashes or restarts before it has talked to the radio for a few seconds is discarded by the bootloader at the next start. The tool reports "The bridge runs <old version> again".

### 7. Phone display (bridge 2.4 or newer)

Tap **Phone** in the title bar. There you switch the optional phone display of the bridge on and off. When it is on, the screen shows the WLAN name, the password and the address:

1. Connect the phone to the WLAN **BrickBridge-XXXX** with the password shown.
2. The page usually opens by itself; otherwise open **http://192.168.4.1** in the browser.

The page shows the devices of the model with state, battery and current, and the 16 channels. No app is needed. When no phone connects for 10 minutes, the bridge switches the WLAN off (**Paused**); **Start WLAN again** brings it back. When the module is off, the bridge runs no WLAN at all.

With an older bridge firmware the screen says that bridge 2.4 is needed.

**Data from the radio on the phone (bridge 2.6+):** copy `SCRIPTS/FUNCTIONS/BBData.lua` to `/SCRIPTS/FUNCTIONS/` and add it once under *Radio settings → Global functions*: switch **ON**, function **Lua script**, value **BBData**. Then the phone page can show the model name, timers, the radio battery and every telemetry sensor of the model as tiles. With LightPad 1.7 the LightPad buttons can also be shown and switched on the phone.

### Close the tool

Tap the red **X** in the top right corner. The PL18 has no RTN key, so the **<** button in the top left takes you back one screen.

## Telemetry

With **Telemetry → Discover new sensors**, the radio finds these sensors:

| Sensor | Meaning |
|--------|---------|
| RxBt / Bat% | Battery of the **weakest** device, useful for battery alarms |
| Curr | Total current of all devices (BuWizz and LEGO hubs) |
| Voltage 1–8 | Battery voltage of **each** device, in list order |
| RQly | Share of connected devices in %. At 0 %, the radio announces "telemetry lost" |
| 1RSS | Weakest Bluetooth signal |

## Safety

If the bridge receives no channel data for 300 ms, all motors stop and servos go back to the centre. BuWizz and SBrick also stop on their own if the connection to the bridge is lost.

## Update protocol (CRSF frame 0x8C, little endian)

| Cmd | Request | Answer |
|---|---|---|
| 0x0F | INFO | … byte 7 chip id, byte 8 = 1 OTA possible (2.3+) |
| 0x12 | FWINFO | 1, chip id (2), max image size (4), running slot, version string |
| 0x20 | BEGIN size(4) | rc |
| 0x21 | DATA off(3), up to 52 bytes | – |
| 0x22 | STATUS | state, err, expected(4), written(4), size(4) |
| 0x23 | END | rc |
| 0x24 | ABORT | rc |
| 0x30 | WEB_GET | enabled, state (0 off, 1 on, 2 paused, 3 error), phones, timeout min, ssid\0, password\0 |
| 0x31 | WEB_SET on | rc |

INFO byte 9 (bridge 2.4+): feature bits, bit 0 = phone display available.

Function script BBData.lua (bridge 2.6+, no answers):

| Cmd | Request |
|---|---|
| 0x40 | VALUES n x (key, int32 LE value x100): key 1 radio battery, 2-4 timer 1-3, 32+i sensor i |
| 0x41 | NAME model name\0, sensor count |
| 0x42 | SENSOR i, prec, unit\0, name\0 |
| 0x43 | TIMER i, name\0 |
| 0x44 | LPCFG stream, mask lo, mask hi (LightPad 1.7+ buttons shown, bit 8 = hazards) |
| 0x45 | LPNAME stream, button 1-9, name\0 (UTF-8) |
| 0x47 | LPSTATE n x (stream, states hi, states lo, hazards) |

From the bridge to BBData: 0xC6 LPTAP stream, button, seq (a tap on the phone; BBData hands it to the LightPad widget over shm var 16).

States: 0 idle, 1 starting, 2 receiving, 3 checking, 4 done (restart), 5 error.
Errors: 1 size, 2 wrong chip, 3 no image, 4 flash, 5 image damaged, 6 timeout, 7 aborted, 8 wrong state.

## Screenshots

The screenshots were rendered with a simulator. Fonts on the real transmitter may look slightly different.

## Changelog

- **v2.6**: The language (DE / EN) is shared with all MisterCreators programs (`/SCRIPTS/mclang.txt`): ModelShare, PortFinder, LightPad, MC Update Center, LED Finder.
- **v2.5**: **Phone** screen: switches the optional phone display of the MC Brick Bridge 2.4 on and off and shows WLAN name, password and address.
- **v2.4**: The *BrickBridge Updater* is now part of Brick Connect: **Firmware** screen in the title bar, shows **Update!** when the SD card has a newer firmware for the bridge. The update code is loaded only while the screen is open. After an update the receiver number is sent to the restarted bridge right away.
- **v2.3**: checks on start that the receiver number of the model is unique on the SD card and offers the next free one; the new number is sent to the bridge right away.
- **v2.2**: Ports screen and servo mode for the BuWizz 3.0 (Powered Up ports 1–4, needs MC Brick Bridge 2.2).
- **v2.1**: The bridge remembers up to 100 devices (needs MC Brick Bridge 2.1). The device list loads faster.
- **v2.0**: Renamed from *BuWizz Connect* to *Brick Connect*. Supports SBrick / SBrick Plus and LEGO Technic, City, BOOST and DUPLO hubs. Up to 8 devices per model. Servo mode for LEGO encoder motors. Needs MC Brick Bridge 2.0.
- **v1.1**: Design matches RC Box PortFinder. English and German. Fixed renaming on the radio.
- **v1.0**: First version (BuWizz Connect).

*BuWizz, SBrick and LEGO are trademarks of their owners. This project is not affiliated with or endorsed by any of them.*
