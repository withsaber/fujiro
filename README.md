# 🔋 Fujiro

A lightweight macOS menu bar app that shows your Fujifilm camera's battery level in real time — right in your menu bar. Built for photographers who tether their camera via USB and want a glanceable battery indicator without opening any apps.

![macOS 13+](https://img.shields.io/badge/macOS-13.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.7%2B-orange)
![License: MIT](https://img.shields.io/badge/License-MIT-green)

## Features

- **Menu bar battery indicator** — shows battery percentage and dynamic icon
- **Live camera model detection** — displays the actual camera model name
- **Auto-refresh** — polls every 30 seconds, with manual refresh on demand
- **Works with any gphoto2-supported Fujifilm camera** — X-T series, X-Pro, X-H, X-S, X-E, X-A, and more
- **Lightweight** — ~180 KB, runs entirely in the background, no dock icon
- **No Xcode required** — builds with a single shell script

## Requirements

- **macOS 13.0** (Ventura) or later
- **gphoto2** (the command-line camera interface tool)

### Installing gphoto2

If you use Homebrew:

```bash
brew install libgphoto2
```

Verify it works:

```bash
gphoto2 --version
```

## Download & Install

### Option A: Pre-built Release

1. Download `Fujiro.app.zip` from the [latest release](../../releases)
2. Unzip it
3. Move `Fujiro.app` to your `Applications` folder
4. Right-click → **Open** (macOS Gatekeeper will warn since the app is ad-hoc signed)
5. The battery icon appears in your menu bar

> **First launch tip:** If macOS blocks the app, run:
> ```bash
> xattr -d com.apple.quarantine /Applications/Fujiro.app
> ```

### Option B: Build from Source

```bash
git clone https://github.com/withsaber/fujiro.git
cd fujiro
./build.sh
open build/Fujiro.app
```

## How to Use

1. **Plug your Fujifilm camera** into your Mac via USB
2. Make sure the camera is **powered on**
3. The menu bar icon changes from a dimmed camera 📷 to a battery icon with percentage
4. Click the icon to see the camera model and refresh manually

## How It Works

Fujiro shells out to [`gphoto2`](https://github.com/gphoto/gphoto2) to read your camera's battery level via the PTP/MTP protocol.

**The macOS `ptpcamerad` workaround:** When you plug in a PTP camera, macOS's `ptpcamerad` daemon immediately claims the USB interface, blocking gphoto2 from communicating. Fujiro detects and kills `ptpcamerad` before each poll using SIGKILL by PID. macOS's launchd respawns it after the read completes — no harm done, and the cycle repeats on the next poll.

## Compatible Cameras

Any Fujifilm camera supported by gphoto2. A non-exhaustive list:

| Series | Models |
|--------|--------|
| X-T series | X-T1, X-T2, X-T3, X-T4, X-T5, X-T50, X-T200 |
| X-Pro series | X-Pro1, X-Pro2, X-Pro3 |
| X-H series | X-H1, X-H2, X-H2S |
| X-S series | X-S10, X-S20 |
| X-E series | X-E1, X-E2, X-E3, X-E4 |
| X-A series | X-A1, X-A2, X-A3, X-A5, X-A7 |

To check if your camera is detected:

```bash
gphoto2 --auto-detect
```

## Project Structure

```
Fujiro/
├── Sources/
│   ├── FujiroApp.swift       # App entry point, menu bar label
│   ├── BatteryMonitor.swift  # Polling state machine
│   ├── GPhoto2Client.swift   # gphoto2 shell-out + ptpcamerad workaround
│   └── MenuView.swift        # Dropdown UI
├── Resources/
│   └── Info.plist            # Bundle metadata
├── build.sh                  # Universal binary build script
├── LICENSE
└── README.md
```

## Troubleshooting

<details>
<summary><b>Camera shows as "No camera connected"</b></summary>

1. Verify gphoto2 can see your camera: `gphoto2 --auto-detect`
2. Make sure the camera is **powered on** and set to USB tether/PC mode
3. Try a different USB cable — some cables are charge-only
4. If using a USB hub, connect directly to the Mac
</details>

<details>
<summary><b>"gphoto2: command not found"</b></summary>

Install it with Homebrew:
```bash
brew install libgphoto2
```
</details>

<details>
<summary><b>Gatekeeper blocks the app on first launch</b></summary>

Right-click the app → **Open** → **Open** in the dialog. Or from Terminal:
```bash
xattr -d com.apple.quarantine /path/to/Fujiro.app
```
</details>

## License

[MIT](LICENSE) © 2025 Saber
