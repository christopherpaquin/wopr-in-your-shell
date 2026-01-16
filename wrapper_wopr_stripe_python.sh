#!/bin/bash
# Wrapper script for wopr_stripe.py
# This script sets environment variables to configure the WOPR stripe animation
# All settings can be overridden by setting environment variables before running

# ============================================================================
# BAND SIZE SETTINGS
# ============================================================================

# BAND_FRAC: Fraction of terminal height for the band (0.0 to 1.0)
#   - 0.65 = 65% of terminal height (default)
#   - 0.75 = 75% of terminal height
#   - 0.90 = 90% of terminal height
#   Higher values = taller band
BAND_FRAC="${BAND_FRAC:-0.90}"

# BAND_MIN: Minimum number of rows for the band
#   - Ensures band is at least this tall even on small terminals
#   - If set too high, may force band to top of screen
#   - Recommended: 8-30 depending on desired height
BAND_MIN="${BAND_MIN:-35}"

# BAND_MAX: Maximum number of rows for the band
#   - Prevents band from getting too tall on large terminals
#   - Recommended: 90-200
BAND_MAX="${BAND_MAX:-200}"

# ============================================================================
# POSITIONING SETTINGS
# ============================================================================

# CENTER_BIAS_ROWS: Vertical offset adjustment (positive = down, negative = up)
#   - 0 = perfectly centered
#   - Positive values move the band DOWN
#   - Negative values move the band UP
#   - Use this to fine-tune vertical positioning
CENTER_BIAS_ROWS="${CENTER_BIAS_ROWS:-10}"

# LOCKED_CENTER_ROW: Lock band to a specific row (1-based, 0 = disabled)
#   - If > 0, band centers around this fixed row
#   - Prevents band from shifting when you change BAND_FRAC
#   - 0 = use terminal's midpoint (default)
LOCKED_CENTER_ROW="${LOCKED_CENTER_ROW:-0}"

# ============================================================================
# VISUAL APPEARANCE SETTINGS
# ============================================================================

# ACTIVE_PCT: Percentage of lamps that blink (0-100)
#   - 95 = 95% of lamps are active (default)
#   - Higher = more blinking lights
#   - Lower = fewer blinking lights
ACTIVE_PCT="${ACTIVE_PCT:-95}"

# RED_PCT: Percentage of active lamps that are red (0-100)
#   - 18 = 18% of active lamps are red (default)
#   - Higher = more red lights
#   - Lower = more amber/yellow lights
RED_PCT="${RED_PCT:-18}"

# ON_CHAR: Character to display when lamp is on
#   - "●" = filled circle (default)
#   - "o" = lowercase o (if ● doesn't display correctly)
ON_CHAR="${ON_CHAR:-●}"

# DIM_CHAR: Character to display when lamp is dim/off
#   - " " = space (default, invisible)
#   - "·" = middle dot (visible dim grid)
DIM_CHAR="${DIM_CHAR:- }"

# ============================================================================
# TIMING SETTINGS (in milliseconds)
# ============================================================================

# RED_MS_MIN: Minimum blink period for red lamps (ms)
#   - Lower = faster flashing
#   - Higher = slower flashing
#   - Default: 120ms (uses SLOW_MS_MIN if not set)
RED_MS_MIN="${RED_MS_MIN:-${SLOW_MS_MIN:-120}}"

# RED_MS_MAX: Maximum blink period for red lamps (ms)
#   - Lower = faster flashing
#   - Higher = slower flashing
#   - Default: 520ms (uses SLOW_MS_MAX if not set)
RED_MS_MAX="${RED_MS_MAX:-${SLOW_MS_MAX:-520}}"

# YELLOW_MS_MIN: Minimum blink period for yellow/amber lamps (ms)
#   - Lower = faster flashing
#   - Higher = slower flashing
#   - Default: 30ms (uses FAST_MS_MIN if not set)
YELLOW_MS_MIN="${YELLOW_MS_MIN:-${FAST_MS_MIN:-30}}"

# YELLOW_MS_MAX: Maximum blink period for yellow/amber lamps (ms)
#   - Lower = faster flashing
#   - Higher = slower flashing
#   - Default: 95ms (uses FAST_MS_MAX if not set)
YELLOW_MS_MAX="${YELLOW_MS_MAX:-${FAST_MS_MAX:-95}}"

# FAST_MS_MIN: Minimum blink period for fast lamps (ms) - fallback for YELLOW_MS_MIN
FAST_MS_MIN="${FAST_MS_MIN:-30}"

# FAST_MS_MAX: Maximum blink period for fast lamps (ms) - fallback for YELLOW_MS_MAX
FAST_MS_MAX="${FAST_MS_MAX:-95}"

# SLOW_MS_MIN: Minimum blink period for slow lamps (ms) - fallback for RED_MS_MIN
SLOW_MS_MIN="${SLOW_MS_MIN:-120}"

# SLOW_MS_MAX: Maximum blink period for slow lamps (ms) - fallback for RED_MS_MAX
SLOW_MS_MAX="${SLOW_MS_MAX:-520}"

# ============================================================================
# PERFORMANCE SETTINGS
# ============================================================================

# MAX_UPDATES_PER_TICK: Maximum lamp updates per animation frame
#   - Higher = smoother but more CPU intensive
#   - Lower = less CPU but may skip some updates
MAX_UPDATES_PER_TICK="${MAX_UPDATES_PER_TICK:-260}"

# TICK_SLEEP_S: Sleep time between animation frames (seconds)
#   - Lower = faster animation, higher CPU
#   - Higher = slower animation, lower CPU
TICK_SLEEP_S="${TICK_SLEEP_S:-0.012}"

# ============================================================================
# RUN THE SCRIPT
# ============================================================================

# Run the Python script with all environment variables set
# Ctrl-C will be handled by the Python script's signal handler
exec python3 "$(dirname "$0")/wopr_stripe.py"
