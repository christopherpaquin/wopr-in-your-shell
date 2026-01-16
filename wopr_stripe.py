#!/usr/bin/env python3
"""
WOPR-style blinking lights stripe (WarGames-inspired)
- Runs until Ctrl-C (reliable immediate exit)
- Auto-sizes to terminal
- Independent per-lamp timers; only updates lamps that are due (no full-screen refresh)
- Centers using terminal size detection
- OPTIONAL: lock a visual center row so the band can get taller without "creeping" upward
"""

import os
import sys
import time
import random
import signal
import shutil
import termios
import tty
from typing import Tuple, List, Optional

# ---------------- Tunables (env overrides) ----------------
BAND_FRAC = float(os.environ.get("BAND_FRAC", "0.85"))
BAND_MIN = int(os.environ.get("BAND_MIN", "8"))
BAND_MAX = int(os.environ.get("BAND_MAX", "90"))

# If >0, the band will be centered around this fixed row (1-based terminal row).
# This prevents the band from shifting when you change BAND_FRAC.
# If 0, the band centers around the terminal's midpoint (default).
LOCKED_CENTER_ROW = int(os.environ.get("LOCKED_CENTER_ROW", "0"))

# If you still want a nudge even with locking, apply after centering:
# Positive moves stripe DOWN, negative moves it UP.
CENTER_BIAS_ROWS = int(os.environ.get("CENTER_BIAS_ROWS", "0"))

ACTIVE_PCT = int(os.environ.get("ACTIVE_PCT", "82"))   # % of lamps that blink (others stay dim)
RED_PCT = int(os.environ.get("RED_PCT", "18"))         # % of active lamps that are red

# Timing (milliseconds)
# Red lamp timing (can be overridden with RED_MS_MIN/MAX)
RED_MS_MIN = int(os.environ.get("RED_MS_MIN", os.environ.get("SLOW_MS_MIN", "120")))
RED_MS_MAX = int(os.environ.get("RED_MS_MAX", os.environ.get("SLOW_MS_MAX", "520")))

# Yellow/amber lamp timing (can be overridden with YELLOW_MS_MIN/MAX)
YELLOW_MS_MIN = int(os.environ.get("YELLOW_MS_MIN", os.environ.get("FAST_MS_MIN", "30")))
YELLOW_MS_MAX = int(os.environ.get("YELLOW_MS_MAX", os.environ.get("FAST_MS_MAX", "95")))

# Legacy support (fallback values)
FAST_MS_MIN = int(os.environ.get("FAST_MS_MIN", "30"))
FAST_MS_MAX = int(os.environ.get("FAST_MS_MAX", "95"))
SLOW_MS_MIN = int(os.environ.get("SLOW_MS_MIN", "120"))
SLOW_MS_MAX = int(os.environ.get("SLOW_MS_MAX", "520"))

ON_CHAR = os.environ.get("ON_CHAR", "●")          # set to "o" if ● looks odd in your font
DIM_CHAR = os.environ.get("DIM_CHAR", " ")        # set to "·" for visible dim grid

MAX_UPDATES_PER_TICK = int(os.environ.get("MAX_UPDATES_PER_TICK", "260"))
TICK_SLEEP_S = float(os.environ.get("TICK_SLEEP_S", "0.012"))  # SIGINT-friendly blocking point
# ----------------------------------------------------------

# 8-bit ANSI colors
C_AMB = '\033[38;5;220m'
C_RED = '\033[38;5;196m'
C_DIM = '\033[38;5;236m'
C_RST = '\033[0m'

# Global state
LINES = 0
COLS = 0
TOP = 0
BOTTOM = 0
BAND_H = 0
TOTAL = 0
is_active: List[int] = []
is_red: List[int] = []
period_ms: List[int] = []
next_ms: List[int] = []
state: List[int] = []


def cleanup():
    """Restore terminal and exit cleanly"""
    sys.stdout.write('\033[0m\033[?25h\033[2J\033[H')
    sys.stdout.flush()
    try:
        import termios
        termios.tcsetattr(sys.stdin.fileno(), termios.TCSADRAIN, original_termios)
    except:
        pass
    sys.exit(0)


def signal_handler(sig, frame):
    """Handle Ctrl-C gracefully"""
    cleanup()


signal.signal(signal.SIGINT, signal_handler)
signal.signal(signal.SIGTERM, signal_handler)

# Save original terminal settings
try:
    original_termios = termios.tcgetattr(sys.stdin.fileno())
except:
    original_termios = None

# Hide cursor and clear screen
sys.stdout.write('\033[?25l\033[2J\033[H')
sys.stdout.flush()


def now_ms() -> int:
    """Get current time in milliseconds"""
    return int(time.time() * 1000)


def rand_range(min_val: int, max_val: int) -> int:
    """Generate random integer in range [min_val, max_val] inclusive"""
    return random.randint(min_val, max_val)


def get_term_size() -> Tuple[int, int]:
    """Get terminal size using shutil.get_terminal_size()"""
    try:
        size = shutil.get_terminal_size()
        return size.lines, size.columns
    except:
        return 24, 80


def compute_geometry() -> Tuple[int, int, int, int, int]:
    """Compute band geometry: returns (lines, cols, band_h, top, bottom)"""
    lines, cols = get_term_size()
    
    # Calculate band height from fraction, then use HALF of that
    band_h = int(round(lines * BAND_FRAC * 0.5))
    
    # Apply min/max constraints
    if band_h < BAND_MIN:
        band_h = BAND_MIN
    if band_h > BAND_MAX:
        band_h = BAND_MAX
    
    # Ensure band is at least 2 rows smaller than terminal to allow centering
    if band_h >= lines:
        band_h = lines - 2
        if band_h < BAND_MIN:
            band_h = BAND_MIN
    
    # Center on the middle row of the terminal
    middle_row = lines // 2
    top = middle_row - (band_h // 2) + CENTER_BIAS_ROWS
    
    if top < 0:
        top = 0
    
    bottom = top + band_h - 1
    if bottom >= lines:
        bottom = lines - 1
        top = bottom - band_h + 1
        if top < 0:
            top = 0
    
    return lines, cols, band_h, top, bottom


def init_band():
    """Initialize the band with random lamp states"""
    global LINES, COLS, BAND_H, TOP, BOTTOM, TOTAL
    global is_active, is_red, period_ms, next_ms, state
    
    LINES, COLS, BAND_H, TOP, BOTTOM = compute_geometry()
    TOTAL = BAND_H * COLS
    
    # Initialize arrays
    is_active = [0] * TOTAL
    is_red = [0] * TOTAL
    period_ms = [0] * TOTAL
    next_ms = [0] * TOTAL
    state = [0] * TOTAL
    
    t0 = now_ms()
    
    # Clear screen
    sys.stdout.write('\033[H\033[2J')
    
    # Draw dim stripe using absolute positioning
    for r in range(BAND_H):
        scr_r = TOP + r + 1
        sys.stdout.write(f'\033[{scr_r};1H')
        for c in range(COLS):
            sys.stdout.write(f'{C_DIM}{DIM_CHAR}{C_RST}')
    
    # Initialize lamp states
    for i in range(TOTAL):
        roll = random.randint(0, 99)
        if roll < ACTIVE_PCT:
            is_active[i] = 1
            is_red[i] = 1 if random.randint(0, 99) < RED_PCT else 0
            
            # Red lamps flash slower, amber/yellow lamps flash faster
            if is_red[i] == 1:
                # Red lamps use red timing (configurable via RED_MS_MIN/MAX)
                period_ms[i] = rand_range(RED_MS_MIN, RED_MS_MAX)
            else:
                # Amber/yellow lamps use yellow timing (configurable via YELLOW_MS_MIN/MAX)
                period_ms[i] = rand_range(YELLOW_MS_MIN, YELLOW_MS_MAX)
            
            next_ms[i] = t0 + random.randint(0, 700)
            state[i] = 0
        else:
            is_active[i] = 0
            is_red[i] = 0
            period_ms[i] = 0
            next_ms[i] = 0
            state[i] = 0
    
    sys.stdout.write(f'\033[{LINES};1H')
    sys.stdout.flush()


def draw_lamp(i: int):
    """Draw a single lamp at index i"""
    r = i // COLS
    c = i % COLS
    
    scr_r = TOP + r + 1
    scr_c = c + 1
    
    if state[i] == 1:
        if is_red[i] == 1:
            sys.stdout.write(f'\033[{scr_r};{scr_c}H{C_RED}{ON_CHAR}{C_RST}')
        else:
            sys.stdout.write(f'\033[{scr_r};{scr_c}H{C_AMB}{ON_CHAR}{C_RST}')
    else:
        sys.stdout.write(f'\033[{scr_r};{scr_c}H{C_DIM}{DIM_CHAR}{C_RST}')


def maybe_resize():
    """Check if terminal was resized and reinitialize if needed"""
    nlines, ncols, nband, ntop, nbottom = compute_geometry()
    if nlines != LINES or ncols != COLS or nband != BAND_H or ntop != TOP or nbottom != BOTTOM:
        init_band()


# Initialize
init_band()

# Main loop
try:
    while True:
        maybe_resize()
        
        now = now_ms()
        updates = 0
        
        # Create a list of all active lamp indices and shuffle for random order
        # This prevents visible refresh patterns by distributing updates across all rows
        active_indices = [i for i in range(TOTAL) if is_active[i] == 1]
        random.shuffle(active_indices)
        
        # Process lamps in random order to avoid visible refresh waves
        for i in active_indices:
            if updates >= MAX_UPDATES_PER_TICK:
                break
            
            if now >= next_ms[i]:
                if state[i] == 0:
                    state[i] = 1
                else:
                    if random.randint(0, 99) < 72:
                        state[i] = 0
                
                draw_lamp(i)
                
                p = period_ms[i]
                jitter = random.randint(-(p // 6), p // 3)
                next_val = now + p + jitter
                if next_val < now + 10:
                    next_val = now + 10
                next_ms[i] = next_val
                
                updates += 1
        
        sys.stdout.write(f'\033[{LINES};1H')
        sys.stdout.flush()
        time.sleep(TICK_SLEEP_S)

except KeyboardInterrupt:
    pass
finally:
    cleanup()
