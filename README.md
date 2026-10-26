![BuWizz Connect](images/banner.png)

# BuWizz Connect

**Version 1.1** · EdgeTX Lua tool for the **MC BuWizz Bridge** · made for the Flysky Paladin PL18 EV (EdgeTX)

**Author:** MisterCreators Custom MOCs

BuWizz Connect lets you pair, name and assign **BuWizz 2.0 and BuWizz 3.0** from your transmitter's touchscreen. Every model gets its own set of BuWizz. When you switch models, the bridge connects the BuWizz of that model and disconnects all others. You don't need the BuWizz app or a phone.

![Main screen](images/main.png)

## How it works

```
EdgeTX mixer ──CRSF──► MC BuWizz Bridge (internal RF module) ──Bluetooth──► BuWizz 2.0 / 3.0
```

The **MC BuWizz Bridge** is a small ESP32 board on the Bluetooth port of the Paladin EV. With a patched EdgeTX firmware, it works as the radio's internal RF module and uses the CRSF protocol. BuWizz Connect talks to the bridge through that module.

## Features

- **Up to 4 BuWizz per model.** You can mix 2.0 and 3.0, for example 4× BuWizz 2.0 or 2× BuWizz 3.0 + 1× BuWizz 2.0.
- **One set per model.** The model's receiver number selects which BuWizz are connected.
- **Automatic channels.** Channels CH1–16 are assigned in list order:

  | Type | Channels | Ports |
  |------|----------|-------|
  | BuWizz 3.0 | 6 | 1–4 Powered Up, 5–6 Power Functions |
  | BuWizz 2.0 | 4 | outputs 1–4 |

- **Your own names.** Use "Crane" or "Tracks" instead of a Bluetooth address. The tool remembers up to 16 BuWizz.
- **Connect and disconnect** a single BuWizz without removing it from the model.
- **Power level** (Slow / Normal / Fast / Ludicrous) and **stop mode** (brake / coast) for each BuWizz.
- **Blink** makes the LEDs of a BuWizz 3.0 flash, so you can see which one it is.
- **Live status** for each BuWizz: connected, battery voltage, current and signal strength.
- **English and German.** Switch the language with one tap. Your choice is saved.
- Same look and controls as **RC Box PortFinder**, which can test and assign the BuWizz ports directly.

## Requirements

- Flysky Paladin PL18 EV with **EdgeTX** and the **internal CRSF patch** (internal RF module on the Bluetooth port)
- **MC BuWizz Bridge** connected to the Bluetooth port
- In the model: **Model → Internal RF → CRSF** switched on

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. Connect your transmitter to your computer via USB and choose **USB Storage (SD)**.
3. Copy `SCRIPTS/TOOLS/BuWizzConnect.lua` to the folder `/SCRIPTS/TOOLS/` on the radio.
4. Eject the transmitter safely.
5. Open the **Tools** menu on the transmitter. **BuWizz Connect** is now listed there.

The tool creates a small settings file, `/SCRIPTS/TOOLS/BuWizzConnect.cfg`, which stores the language.

## How to use

### 1. Give every model its own receiver number

Go to **Model → Internal RF → Receiver** and set a number from 0 to 63 that no other model uses. The bridge stores the BuWizz list under this number. Models with the same number share the same BuWizz.

### 2. Add a BuWizz

![Search](images/scan.png)

- Switch the BuWizz on. It must **not** be connected to the BuWizz app.
- Tap **+ BuWizz**. The search takes about 5 seconds.
- Tap a result to add it to the current model. New BuWizz get the names "BuWizz 1", "BuWizz 2" and so on.

You can also use the **Bind** button under Model → Internal RF. It adds the BuWizz with the strongest signal.

### 3. Rename and set up

![Details](images/detail.png)

Tap a BuWizz on the main screen to open its details:

| Button | Function |
|--------|----------|
| **Rename** | Opens the keyboard (max. 16 characters) |
| **Add to model / Remove from model** | Adds the BuWizz to the current model or removes it |
| **Connect / Disconnect** | Disconnects the BuWizz for now. It stays in the model and keeps its channels |
| **Blink (3.0)** | Flashes the LEDs of a BuWizz 3.0 for 4 seconds |
| **Power** | Slow, Normal, Fast or Ludicrous |
| **Stop** | Brake or coast when the stick is centered or the signal is lost |
| **Move up / Move down** | Changes the order, and with it the channel blocks |
| **Forget** | Removes the BuWizz from all models (asks first) |

![Keyboard](images/keyboard.png)

### 4. All BuWizz

![All BuWizz](images/all.png)

**All BuWizz** lists every BuWizz the bridge knows. A yellow bar marks the ones in the current model. Tap one to open its details, for example to add it to this model.

### Close the tool

Tap the red **X** in the top right corner. The PL18 has no RTN key, so the **<** button in the top left takes you back one screen.

## Telemetry

With **Telemetry → Discover new sensors**, the radio finds these sensors:

| Sensor | Meaning |
|--------|---------|
| RxBt / Bat% | Battery of the **weakest** BuWizz, useful for battery alarms |
| Curr | Total current of all BuWizz |
| Voltage 1–4 | Battery voltage of **each** BuWizz, in list order |
| RQly | Share of connected BuWizz in %. At 0 %, the radio announces "telemetry lost" |
| 1RSS | Weakest Bluetooth signal |

## Safety

If the bridge receives no channel data for 300 ms, all motors stop. The BuWizz 3.0 also stops on its own if the connection to the bridge is lost.

## Screenshots

The screenshots were rendered with a simulator. Fonts on the real transmitter may look slightly different.

## Changelog

- **v1.1**: Design matches RC Box PortFinder. English and German. Fixed renaming on the radio.
- **v1.0**: First version.

*BuWizz is a trademark of its owner. This project is not affiliated with BuWizz.*
