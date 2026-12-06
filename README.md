# ESP32 smart power meter

An ESP32 reads an INA219 current and voltage sensor over I2C and streams bus voltage, current and power over serial. A Processing dashboard plots the readings live, tracks energy and charge, and can log every sample to CSV.

![Live dashboard showing voltage, current and power graphs](images/dashboard.jpg)

## Hardware

- ESP32 development board
- Adafruit INA219 breakout, wired to I2C on GPIO 20 (SDA) and GPIO 19 (SCL)

<img src="images/wiring.jpg" alt="ESP32 wired to the INA219 sensor" width="360">

## Files

| File | What it does |
|---|---|
| `ESP32_SmartMeter_Code.ino` | Arduino IDE sketch: starts the INA219 and prints bus voltage, shunt voltage, current and power |
| `ESP_Smart_Meter_GUI.pde` | Processing dashboard: live graphs, running energy (mWh) and charge (mAh), CSV logging and a voltage threshold alert |

## Dashboard controls

| Key | Action |
|---|---|
| L | Start or stop CSV logging |
| P | Pause or resume the display |
| C | Clear the graphs |
| R | Reset energy and charge |
| U | Switch units (mA and mW, or A and W) |
| T | Set a voltage threshold |

## Run it

1. Install the Adafruit INA219 library in the Arduino IDE and flash `ESP32_SmartMeter_Code.ino`.
2. Open `ESP_Smart_Meter_GUI.pde` in Processing, set the serial port index and baud rate in `setup()` to match your board, and run it.

The dashboard reads one line per sample with `V=`, `mA=`, `mW=`, `mWh=` and `mAh=` fields. The sketch in this repo prints the basic readings in a simpler format, so match its print lines to the dashboard's parser before connecting the two.

More photos and write-up: [michaeldang.me](https://michaeldang.me/projects).
