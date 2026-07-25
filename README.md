# MeshCore Heltec V4 SEN0463

An overlay firmware project for a DFRobot SEN0463 Geiger sensor on a Heltec
WiFi LoRa 32 V4/V4.3. It applies a small, project-specific patch on top of
MeshCore's `simple_sensor` firmware rather than vendoring MeshCore itself.

The resulting node is a non-repeater sensor with pulse-derived radiation
telemetry, rolling alarm logic, persisted automatic baseline calibration, and
public MeshCore hashtag status and alert messages.

## Repository Layout

This GitHub repository contains only project-owned files:

| Path | Purpose |
|---|---|
| `patches/0001-heltec-v4-sen0463.patch` | Source changes applied to MeshCore. |
| `scripts/upstream.env` | Pinned, tested MeshCore repository and commit. |
| `scripts/bootstrap.sh` | Fetches the ignored upstream checkout and applies the patch. |
| `scripts/build.sh` | Reproducible Heltec V4 build wrapper. |
| `scripts/update-upstream.sh` | Tests a newer upstream ref without changing the pin. |

`vendor/MeshCore/` is deliberately ignored. It is a local checkout created by
the bootstrap script and is never committed to this repository.

The default source pin is an exact MeshCore commit, not an unpinned `main`
branch. This keeps builds reproducible. A newer upstream revision should be
tested and rebased deliberately before it becomes the new pin.

## Hardware

| SEN0463 | Heltec V4 |
|---|---|
| `D` | `GPIO6` |
| `+` | `3V3` |
| `-` | `GND` |

The SEN0463 output is active-low. Firmware uses GPIO6 with `INPUT_PULLUP` and
a falling-edge ISR. Do not power the sensor from `5V` or `VE`. Connect the
LoRa antenna before using the radio.

## Features

- Rolling CPS over 10 seconds and CPM over 1, 10, and 60 minutes.
- Estimated `uSv/h` using the SEN0463 nominal factor of 153.8 CPM per uSv/h.
- Cayenne LPP telemetry channels 2 through 8 for Geiger data.
- Authenticated telemetry and remote CLI; blank-password telemetry is denied.
- Automatic baseline calibration using 24 hourly CPM samples, a two-hour trim
  at each end, a 5-50 CPM acceptance range, and a +/-20% guard after the first
  accepted calibration.
- Persistent manual and automatic baseline configuration in SPIFFS.
- Two-message periodic status publications and two-message alarm publications to
  independently configured public hashtag channels.
- No sensor forwarding or repeater configuration is required.

`uSv/h` is an estimate, not a calibrated dose measurement. This project is a
trend and alerting instrument, not a medical or emergency decision device.

## Build From Scratch

Requirements:

- Git
- Bash
- PlatformIO Core available as `pio`
- Internet access for the initial upstream clone and PlatformIO dependencies

Clone this overlay repository, bootstrap its pinned MeshCore source, and build:

```bash
git clone https://github.com/NeVroe/meshcore-heltec-v4-SEN0463.git
cd meshcore-heltec-v4-SEN0463
./scripts/bootstrap.sh
./scripts/build.sh
```

The build wrapper always restores the pinned upstream commit and reapplies the
patch before invoking PlatformIO:

```bash
./scripts/build.sh
```

The resulting image is at:

```text
vendor/MeshCore/.pio/build/heltec_v4_sensor/firmware.bin
```

On Linux, grant serial access and then start a new login session:

```bash
sudo usermod -aG dialout "$USER"
```

## Flashing

Try PlatformIO first:

```bash
./scripts/build.sh -t upload --upload-port /dev/ttyACM0
```

Heltec V4 native USB may race while PlatformIO switches to the ESP32-S3
bootloader. If upload fails with a missing port or `BrokenPipeError`, use the
manual path.

1. Hold **BOOT**, press and release **RST**, then release **BOOT**.
2. Confirm `/dev/ttyACM0` is `USB JTAG/serial debug unit`.
3. Run:

```bash
python3 "$HOME/.platformio/packages/tool-esptoolpy/esptool.py" \
  --chip esp32s3 --port /dev/ttyACM0 --baud 921600 \
  --before no_reset --after hard_reset write_flash -z \
  0x0 vendor/MeshCore/.pio/build/heltec_v4_sensor/bootloader.bin \
  0x8000 vendor/MeshCore/.pio/build/heltec_v4_sensor/partitions.bin \
  0xe000 "$HOME/.platformio/packages/framework-arduinoespressif32/tools/partitions/boot_app0.bin" \
  0x10000 vendor/MeshCore/.pio/build/heltec_v4_sensor/firmware.bin
```

If the board remains in bootloader mode, press **RST** once without BOOT. This
does not erase the SPIFFS identity, radio settings, baseline, or channel
configuration.

## Device Configuration

After flashing, configure the deployment through the serial CLI rather than
compiling device-specific values into the image:

```text
set name <node-name>
password <strong-admin-password>
set radio 869.6179809,62.5,8,8
set tx 10
geiger channel #<status-channel>
geiger alert channel #<alert-channel>
```

The radio profile is `869.6179809 MHz`, `62.5 kHz`, `SF8`, and `CR8`. On this
Heltec V4 target, `set tx 10` maps through the board PA to approximately 22 dBm
RF output. Reset after `set radio`. Replace every angle-bracket placeholder
before sending it to the device; the brackets are not valid CLI characters.

## Geiger CLI

| Command | Effect |
|---|---|
| `geiger` | Current CPS, CPM, estimated `uSv/h`, alarm state, and active background baseline. |
| `baseline` | Current CPM baseline, source, auto state, and 24-hour calibration progress. |
| `baseline <CPM>` | Save a manual baseline and disable auto-calibration. |
| `baseline auto` | Enable auto-calibration and start a new 24-hour collection. |
| `baseline auto off` | Stop auto updates and retain the current baseline. |
| `baseline reset` | Restore `25.0 CPM`, remove the saved calibration, and enable auto-calibration. |
| `geiger channel` | Show the periodic status channel. |
| `geiger channel <#name>` | Save the periodic status channel. |
| `geiger channel off` | Disable periodic status messages. |
| `geiger channel interval` | Show the periodic status interval. |
| `geiger channel interval <hours>` | Save a 1-168 hour status interval. The default is 24 hours; each interval sends a two-message status pair. |
| `geiger channel send` | Send the current status pair immediately. |
| `geiger alert channel` | Show the alarm channel. |
| `geiger alert channel <#name>` | Save the alarm channel. |
| `geiger alert channel off` | Disable group alarm messages. |
| `geiger alert channel send` | Send an `ALERT: TEST` pair without changing alarm state. |

Group channel names start with `#` and may use letters, digits, `-`, and `_`.
They are public, unauthenticated MeshCore messages with no delivery ACK.

## Status And Alarm Output

Normal status messages begin with the alarm state and estimated dose-rate,
followed by either the persistent automatic estimate or the configured
baseline:

```text
Status: NORMAL

uSv/h: 0.161
Estimated background: 24.8 CPM (0.161 uSv/h)
```

The second status message contains CPM and CPS windows. Alert summaries use the
same multiline structure and are followed by a concise threshold explanation.

## Updating MeshCore

To attempt the latest upstream main branch without changing the tested pin:

```bash
./scripts/update-upstream.sh origin/main
pio run --project-dir vendor/MeshCore -e heltec_v4_sensor
```

If the patch does not apply cleanly, the script stops without changing this
overlay repository. After successful build and hardware validation, rebase the
customization, update `UPSTREAM_REF` in `scripts/upstream.env`, regenerate the
patch as described in `patches/README.md`, and commit those project files.
