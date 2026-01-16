# 🎮 WOPR Stripe Animation

![WOPR Console](wargames.gif)

![Python](https://img.shields.io/badge/python-3.6+-blue.svg)
![Bash](https://img.shields.io/badge/bash-4.0+-green.svg)
![License](https://img.shields.io/badge/license-MIT-orange.svg)
![Platform](https://img.shields.io/badge/platform-Linux-lightgrey.svg)

> A WarGames-inspired animated stripe of blinking lights that displays in your terminal. Features independent per-lamp timers, smooth animation, and customizable appearance and timing.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Quick Start](#quick-start)
- [Example](#example)
- [Architecture](#architecture)
- [Wrapper Scripts](#wrapper-scripts)
  - [Python Wrapper](#python-wrapper)
  - [Bash Wrapper](#bash-wrapper)
- [Core Scripts](#core-scripts)
  - [Python Implementation](#python-implementation)
  - [Bash Implementation](#bash-implementation)
- [Configuration Options](#configuration-options)
- [Examples](#examples)
- [Technical Details](#technical-details)
- [Troubleshooting](#troubleshooting)
- [File Structure](#file-structure)
- [License](#license)

---

## 🎯 Overview

The WOPR Stripe creates a centered band of animated lights across your terminal screen, with red and yellow/amber lamps that blink at different speeds. The animation is smooth and efficient, only updating lamps that are due for a state change.

**Key Features:**
- ⚡ **Efficient Animation** - Only updates lamps that are due, no full-screen refresh
- 🎨 **Customizable** - Extensive configuration options via environment variables
- 🔄 **Auto-Resize** - Automatically adapts to terminal size changes
- 🎯 **Centered Display** - Smart centering with adjustable bias
- 🛡️ **Clean Exit** - Properly restores terminal state on Ctrl-C

---

## 🚀 Quick Start

### Using the Python Wrapper (Recommended)

```bash
./wrapper_wopr_stripe_python.sh
```

### Using the Bash Wrapper

```bash
./wrapper_wopr_stripe_bash.sh
```

### Direct Execution

You can also run the scripts directly:

```bash
# Python version
python3 wopr_stripe.py

# Bash version
./wopr_stripe.sh
```

**Press `Ctrl-C` to exit cleanly.**

---

## 📸 Example

Here's what the WOPR Stripe animation looks like in action:

![WOPR Python Animation](wopr-python.png)

The animation displays a centered band of blinking red and amber/yellow lights across your terminal, creating a WarGames-inspired visual effect.

---

## 🏗️ Architecture

The project consists of two implementation approaches, each with its own wrapper script:

### Implementation Options

1. **Python Implementation** (`wopr_stripe.py`)
   - More maintainable and feature-rich
   - Uses `shutil.get_terminal_size()` for terminal detection
   - Recommended for most users

2. **Bash Implementation** (`wopr_stripe.sh`)
   - Pure bash, no dependencies
   - Uses DSR (Device Status Report) for terminal detection
   - Good for systems without Python

### Wrapper Scripts

Both implementations have wrapper scripts that provide:
- **Default Configuration** - Sensible defaults for all settings
- **Environment Variable Support** - Override any setting via environment variables
- **Documentation** - Inline comments explaining each option
- **Easy Execution** - Simple one-command execution

---

## 📦 Wrapper Scripts

### Python Wrapper

**File:** `wrapper_wopr_stripe_python.sh`

The Python wrapper script (`wrapper_wopr_stripe_python.sh`) is a configuration layer that:

1. **Sets default values** for all configuration options
2. **Allows environment variable overrides** - Override any setting by setting an environment variable before running
3. **Documents all options** with inline comments explaining what each setting does
4. **Executes the Python script** (`wopr_stripe.py`) with all environment variables properly set

#### Configuration Sections

The wrapper script is organized into logical sections:

- **Band Size Settings** - Controls the height of the animated band
- **Positioning Settings** - Controls vertical positioning and centering
- **Visual Appearance Settings** - Controls colors, characters, and lamp distribution
- **Timing Settings** - Controls flashing speeds for red and yellow lamps
- **Performance Settings** - Controls animation smoothness and CPU usage

#### Example: Customizing Settings

You can modify the wrapper script directly, or override settings via environment variables:

```bash
# Make the band taller and slower
BAND_FRAC=0.95 RED_MS_MIN=200 RED_MS_MAX=800 ./wrapper_wopr_stripe_python.sh

# More red lights, faster yellow flashing
RED_PCT=30 YELLOW_MS_MIN=20 YELLOW_MS_MAX=60 ./wrapper_wopr_stripe_python.sh
```

---

### Bash Wrapper

**File:** `wrapper_wopr_stripe_bash.sh`

The Bash wrapper script (`wrapper_wopr_stripe_bash.sh`) provides a simple interface to run the Bash implementation with custom settings:

```bash
# Default execution
./wrapper_wopr_stripe_bash.sh

# With custom settings
CENTER_BIAS_ROWS=10 BAND_FRAC=0.90 BAND_MAX=30 BAND_MIN=30 ./wrapper_wopr_stripe_bash.sh
```

This wrapper sets environment variables and executes `wopr_stripe.sh` with the specified configuration.

---

## 💻 Core Scripts

### Python Implementation

**File:** `wopr_stripe.py`

The Python script implements the animation engine with the following architecture:

#### Initialization Phase

1. **Terminal Detection** - Uses `shutil.get_terminal_size()` to get terminal dimensions
2. **Geometry Calculation** - Computes:
   - Band height (half of configured fraction)
   - Top and bottom row positions (centered on middle row)
   - Total number of lamps (band_height × terminal_width)
3. **Lamp Initialization** - For each lamp:
   - Randomly determines if it's active (based on `ACTIVE_PCT`)
   - If active, randomly assigns color (red or yellow based on `RED_PCT`)
   - Sets initial timing based on color (red = slow, yellow = fast)
   - Sets random initial delay so lamps don't all start at once

#### Animation Loop

The main animation loop runs continuously:

1. **Resize Detection** - Checks if terminal was resized and reinitializes if needed
2. **Randomized Processing** - Each iteration:
   - Creates a shuffled list of all active lamp indices
   - Processes lamps in random order (prevents visible refresh patterns)
   - Respects `MAX_UPDATES_PER_TICK` limit to control CPU usage
3. **Lamp Updates** - For each lamp that's due:
   - Toggles state (on/off) based on timing
   - Draws the lamp at its screen position using ANSI escape codes
   - Calculates next update time with jitter for natural variation
4. **Screen Refresh** - Flushes output and sleeps briefly before next iteration

#### Key Features

- **Independent Timers** - Each lamp has its own timer, so updates are distributed naturally
- **No Full-Screen Refresh** - Only individual lamps are updated, not the entire screen
- **Randomized Order** - Lamps are processed in random order each iteration to prevent visible patterns
- **Efficient Updates** - Only lamps that are due for an update are processed
- **Clean Exit** - Properly restores terminal state on Ctrl-C

---

### Bash Implementation

**File:** `wopr_stripe.sh`

The Bash script provides a pure bash implementation with similar functionality:

#### Terminal Detection

- Uses **DSR (Device Status Report)** for accurate terminal size detection
- Falls back to `tput` if DSR is not available
- Provides real cursor addressing geometry for GNOME Terminal/VTE

#### Features

- **Pure Bash** - No external dependencies beyond standard Unix utilities
- **DSR-based Detection** - More accurate terminal size detection for VTE-based terminals
- **Same Configuration** - Uses the same environment variables as the Python version
- **Efficient Processing** - Processes lamps in order with update limits

#### Differences from Python Version

- Uses bash arrays for lamp state management
- Terminal size detection via DSR instead of Python's `shutil`
- Slightly different randomization approach (bash `$RANDOM`)

---

## ⚙️ Configuration Options

All configuration is done via environment variables. Both wrapper scripts set defaults, but you can override any setting.

### Band Size Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `BAND_FRAC` | `0.90` | Fraction of terminal height (0.0-1.0). The actual band height is **half** of this value. |
| `BAND_MIN` | `35` | Minimum number of rows for the band |
| `BAND_MAX` | `200` | Maximum number of rows for the band |

### Positioning Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `CENTER_BIAS_ROWS` | `10` | Vertical offset adjustment. Positive = down, negative = up |
| `LOCKED_CENTER_ROW` | `0` | Lock band to specific row (1-based). 0 = use terminal midpoint |

### Visual Appearance Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `ACTIVE_PCT` | `95` | Percentage of lamps that blink (0-100) |
| `RED_PCT` | `18` | Percentage of active lamps that are red (0-100) |
| `ON_CHAR` | `●` | Character displayed when lamp is on |
| `DIM_CHAR` | ` ` | Character displayed when lamp is dim/off (space = invisible) |

### Timing Settings (milliseconds)

| Variable | Default | Description |
|----------|---------|-------------|
| `RED_MS_MIN` | `120` | Minimum blink period for red lamps |
| `RED_MS_MAX` | `520` | Maximum blink period for red lamps |
| `YELLOW_MS_MIN` | `30` | Minimum blink period for yellow/amber lamps |
| `YELLOW_MS_MAX` | `95` | Maximum blink period for yellow/amber lamps |

**Note:** Lower values = faster flashing, higher values = slower flashing.

### Performance Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `MAX_UPDATES_PER_TICK` | `260` | Maximum lamp updates per animation frame |
| `TICK_SLEEP_S` | `0.012` | Sleep time between animation frames (seconds) |

---

## 📝 Examples

### Make Red Dots Flash Faster

```bash
RED_MS_MIN=80 RED_MS_MAX=300 ./wrapper_wopr_stripe_python.sh
```

### Make Yellow Dots Flash Slower

```bash
YELLOW_MS_MIN=50 YELLOW_MS_MAX=150 ./wrapper_wopr_stripe_python.sh
```

### More Red Lights, Taller Band

```bash
RED_PCT=30 BAND_FRAC=0.95 ./wrapper_wopr_stripe_python.sh
```

### Visible Dim Grid (for debugging)

```bash
DIM_CHAR="·" ./wrapper_wopr_stripe_python.sh
```

### Custom Configuration File

You can also create a custom wrapper script:

```bash
#!/bin/bash
# Custom configuration
BAND_FRAC=0.85
ACTIVE_PCT=90
RED_PCT=25
RED_MS_MIN=100
RED_MS_MAX=400
YELLOW_MS_MIN=25
YELLOW_MS_MAX=80

# Export and run
export BAND_FRAC ACTIVE_PCT RED_PCT RED_MS_MIN RED_MS_MAX YELLOW_MS_MIN YELLOW_MS_MAX
exec python3 "$(dirname "$0")/wopr_stripe.py"
```

---

## 🔧 Technical Details

### Terminal Control

The scripts use ANSI escape codes for:

- **Cursor positioning**: `\033[row;colH`
- **Color codes**: `\033[38;5;colorm` (8-bit color)
- **Cursor hiding**: `\033[?25l`
- **Screen clearing**: `\033[2J`

### Color Codes

- **Amber/Yellow**: `\033[38;5;220m` (color index 220)
- **Red**: `\033[38;5;196m` (color index 196)
- **Dim**: `\033[38;5;236m` (color index 236)

### Signal Handling

Both scripts properly handle:

- `SIGINT` (Ctrl-C) - Clean exit with terminal restoration
- `SIGTERM` - Clean exit with terminal restoration
- Terminal resize - Automatically recalculates geometry

### Terminal Compatibility

- **Python Version**: Works with any terminal that supports ANSI escape codes
- **Bash Version**: Optimized for VTE-based terminals (GNOME Terminal, Terminator, etc.) using DSR

---

## 🐛 Troubleshooting

### Band Not Centered

- Check `CENTER_BIAS_ROWS` - try setting to `0` for perfect centering
- Verify terminal size detection is working
- Try the Python version if the Bash version has centering issues

### Too Many/Few Lamps Flashing

- Adjust `ACTIVE_PCT` (higher = more lamps active)
- Check that `BAND_FRAC` isn't too small

### Animation Too Fast/Slow

- Adjust `RED_MS_MIN/MAX` for red dots
- Adjust `YELLOW_MS_MIN/MAX` for yellow dots
- Lower values = faster, higher values = slower

### High CPU Usage

- Increase `TICK_SLEEP_S` (e.g., `0.020` for slower updates)
- Decrease `MAX_UPDATES_PER_TICK` (e.g., `200` for fewer updates per frame)

### Terminal Size Detection Issues

- **Python version**: Should work on most terminals
- **Bash version**: If DSR fails, it falls back to `tput`, but may be less accurate

---

## 📁 File Structure

```
WOPR/
├── README.md                      # This file
├── .gitignore                     # Git ignore rules
│
├── wrapper_wopr_stripe_python.sh  # Python wrapper (recommended)
├── wrapper_wopr_stripe_bash.sh    # Bash wrapper
│
├── wopr_stripe.py                 # Python implementation
└── wopr_stripe.sh                 # Bash implementation
```

### File Descriptions

| File | Description |
|------|-------------|
| `wrapper_wopr_stripe_python.sh` | Configuration wrapper for Python implementation (recommended) |
| `wrapper_wopr_stripe_bash.sh` | Configuration wrapper for Bash implementation |
| `wopr_stripe.py` | Main Python animation script |
| `wopr_stripe.sh` | Main Bash animation script |
| `README.md` | Project documentation |
| `.gitignore` | Git ignore rules (excludes `__pycache__/`, `*.pyc`, etc.) |

---

## 📄 License

This is a personal script project. Feel free to modify and use as needed.

---

## 🏷️ Tags

`terminal` `animation` `wargames` `python` `bash` `ansi` `terminal-art` `cli` `retro` `blinking-lights` `wopr` `terminal-effects` `ascii-art` `terminal-animation`

---

**Enjoy your WarGames-inspired terminal animation!** 🎮✨
