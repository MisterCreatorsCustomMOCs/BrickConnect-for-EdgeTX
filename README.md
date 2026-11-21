![Brick Connect](images/banner.png)

# Brick Connect

**Version 2.3** · EdgeTX Lua tool for the **MC Brick Bridge** · made for the Flysky Paladin PL18 EV (EdgeTX)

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
- **English and German.** Switch the language with one tap. Your choice is saved.
- Same look and controls as **PortFinder**. Its setup **Brick Bridge** shows the devices of the model with their names, so you can test and assign every port directly.

## Requirements

- Flysky Paladin PL18 EV with **EdgeTX** and the **internal CRSF patch** (internal RF module on the Bluetooth port)
- **MC Brick Bridge 2.2** connected to the Bluetooth port (with bridge firmware 1.x the tool asks you to update)
- In the model: **Model → Internal RF → CRSF** switched on

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. Connect your transmitter to your computer via USB and choose **USB Storage (SD)**.
3. Copy `SCRIPTS/TOOLS/BrickConnect.lua` to the folder `/SCRIPTS/TOOLS/` on the radio.
   If you used BuWizz Connect before, delete `/SCRIPTS/TOOLS/BuWizzConnect.lua` (and `BuWizzConnect.cfg`).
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

## Screenshots

The screenshots were rendered with a simulator. Fonts on the real transmitter may look slightly different.

## Changelog

- **v2.3**: checks on start that the receiver number of the model is unique on the SD card and offers the next free one; the new number is sent to the bridge right away.
- **v2.2**: Ports screen and servo mode for the BuWizz 3.0 (Powered Up ports 1–4, needs MC Brick Bridge 2.2).
- **v2.1**: The bridge remembers up to 100 devices (needs MC Brick Bridge 2.1). The device list loads faster.
- **v2.0**: Renamed from *BuWizz Connect* to *Brick Connect*. Supports SBrick / SBrick Plus and LEGO Technic, City, BOOST and DUPLO hubs. Up to 8 devices per model. Servo mode for LEGO encoder motors. Needs MC Brick Bridge 2.0.
- **v1.1**: Design matches RC Box PortFinder. English and German. Fixed renaming on the radio.
- **v1.0**: First version (BuWizz Connect).

*BuWizz, SBrick and LEGO are trademarks of their owners. This project is not affiliated with or endorsed by any of them.*
