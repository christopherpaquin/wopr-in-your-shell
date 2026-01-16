#!/usr/bin/env bash
# WOPR-style blinking lights stripe (WarGames-inspired)
# - Runs until Ctrl-C (reliable immediate exit)
# - Auto-sizes to terminal
# - Independent per-lamp timers; only updates lamps that are due (no full-screen refresh)
# - Centers using REAL cursor geometry (DSR) for GNOME Terminal/VTE
# - OPTIONAL: lock a visual center row so the band can get taller without "creeping" upward

set -u  # intentionally NOT using -e/-o pipefail to keep SIGINT handling predictable

# ---------------- Tunables (env overrides) ----------------
BAND_FRAC="${BAND_FRAC:-0.85}"   # stripe height fraction
BAND_MIN="${BAND_MIN:-8}"
BAND_MAX="${BAND_MAX:-90}"

# If >0, the band will be centered around this fixed row (1-based terminal row).
# This prevents the band from shifting when you change BAND_FRAC.
# If 0, the band centers around the terminal's midpoint (default).
LOCKED_CENTER_ROW="${LOCKED_CENTER_ROW:-0}"

# If you still want a nudge even with locking, apply after centering:
# Positive moves stripe DOWN, negative moves it UP.
CENTER_BIAS_ROWS="${CENTER_BIAS_ROWS:-0}"

ACTIVE_PCT="${ACTIVE_PCT:-82}"   # % of lamps that blink (others stay dim)
RED_PCT="${RED_PCT:-18}"         # % of active lamps that are red

# Timing (milliseconds)
FAST_MS_MIN="${FAST_MS_MIN:-30}"
FAST_MS_MAX="${FAST_MS_MAX:-95}"
SLOW_MS_MIN="${SLOW_MS_MIN:-120}"
SLOW_MS_MAX="${SLOW_MS_MAX:-520}"

ON_CHAR="${ON_CHAR:-●}"          # set to "o" if ● looks odd in your font
DIM_CHAR="${DIM_CHAR:- }"        # set to "·" for visible dim grid

MAX_UPDATES_PER_TICK="${MAX_UPDATES_PER_TICK:-260}"
TICK_SLEEP_S="${TICK_SLEEP_S:-0.012}"  # SIGINT-friendly blocking point
# ----------------------------------------------------------

# 8-bit ANSI colors
C_AMB=$'\033[38;5;220m'
C_RED=$'\033[38;5;196m'
C_DIM=$'\033[38;5;236m'
C_RST=$'\033[0m'

cleanup() {
  tput cnorm 2>/dev/null || true
  printf "\033[0m\033[?25h\033[2J\033[H"
}

trap 'cleanup; exit 0' INT TERM
trap 'cleanup' EXIT

tput civis 2>/dev/null || true
printf "\033[?25l\033[2J\033[H"

now_ms() {
  local t
  t="$(date +%s%3N 2>/dev/null)" || true
  if [[ -n "${t:-}" && "${t}" =~ ^[0-9]+$ ]]; then
    echo "$t"
  else
    echo $(( $(date +%s) * 1000 ))
  fi
}

rand_range() { # inclusive min max
  local min="$1" max="$2"
  echo $(( min + (RANDOM % (max - min + 1)) ))
}

# ---- Real terminal size via DSR (cursor position report) --------------------
# Returns: "rows cols" using actual cursor addressing geometry.
# Falls back to tput if DSR is not available (e.g., non-interactive).
get_term_size() {
  local rows cols reply

  if [[ ! -t 0 || ! -t 1 ]]; then
    rows="$(tput lines 2>/dev/null || echo 24)"
    cols="$(tput cols 2>/dev/null || echo 80)"
    printf "%s %s\n" "$rows" "$cols"
    return
  fi

  local oldstty
  oldstty="$(stty -g 2>/dev/null || true)"

  stty -echo -icanon time 1 min 0 2>/dev/null || true

  printf '\033[999;999H\033[6n' > /dev/tty

  reply=""
  IFS= read -r -d R reply < /dev/tty || true

  [[ -n "$oldstty" ]] && stty "$oldstty" 2>/dev/null || true

  if [[ "$reply" =~ $'\033''\[([0-9]+);([0-9]+)$' ]]; then
    rows="${BASH_REMATCH[1]}"
    cols="${BASH_REMATCH[2]}"
    printf "%s %s\n" "$rows" "$cols"
  else
    rows="$(tput lines 2>/dev/null || echo 24)"
    cols="$(tput cols 2>/dev/null || echo 80)"
    printf "%s %s\n" "$rows" "$cols"
  fi
}

# Globals for current geometry
LINES=0 COLS=0 TOP=0 BOTTOM=0 BAND_H=0 TOTAL=0
declare -a is_active is_red period_ms next_ms state

compute_geometry() {
  local lines cols band_h top bottom center

  read -r lines cols < <(get_term_size)

  if command -v awk >/dev/null 2>&1; then
    band_h="$(awk -v l="$lines" -v f="$BAND_FRAC" 'BEGIN { printf "%d", (l*f)+0.5 }')"
  else
    # fallback approx for 0.65
    band_h=$(( (lines * 65 + 50) / 100 ))
  fi

  (( band_h < BAND_MIN )) && band_h="$BAND_MIN"
  (( band_h > BAND_MAX )) && band_h="$BAND_MAX"
  # Ensure band is at least 2 rows smaller than terminal to allow centering
  if (( band_h >= lines )); then
    band_h=$(( lines - 2 ))
    (( band_h < BAND_MIN )) && band_h="$BAND_MIN"
  fi

  # Lock center row if requested (1-based). Otherwise center in terminal.
  if (( LOCKED_CENTER_ROW > 0 )); then
    # Center band around the locked row (convert to 0-based)
    center=$(( LOCKED_CENTER_ROW - 1 ))
    top=$(( center - (band_h - 1) / 2 + CENTER_BIAS_ROWS ))
  else
    # Center band in terminal: equal space above and below
    # Use (lines - band_h) / 2 for proper centering
    top=$(( (lines - band_h) / 2 + CENTER_BIAS_ROWS ))
  fi
  (( top < 0 )) && top=0

  bottom=$(( top + band_h - 1 ))
  if (( bottom >= lines )); then
    bottom=$(( lines - 1 ))
    top=$(( bottom - band_h + 1 ))
    (( top < 0 )) && top=0
  fi

  printf "%s %s %s %s %s\n" "$lines" "$cols" "$band_h" "$top" "$bottom"
}

init_band() {
  read -r LINES COLS BAND_H TOP BOTTOM < <(compute_geometry)
  TOTAL=$((BAND_H * COLS))

  is_active=()
  is_red=()
  period_ms=()
  next_ms=()
  state=()

  local t0 roll
  t0="$(now_ms)"

  printf "\033[H\033[2J"

  # Draw dim stripe using absolute positioning (NO newlines).
  for ((r=0; r<BAND_H; r++)); do
    scr_r=$(( TOP + r + 1 ))
    printf "\033[%d;1H" "$scr_r"
    for ((c=0; c<COLS; c++)); do
      printf "%b%s%b" "$C_DIM" "$DIM_CHAR" "$C_RST"
    done
  done

  for ((i=0; i<TOTAL; i++)); do
    roll=$((RANDOM % 100))
    if (( roll < ACTIVE_PCT )); then
      is_active[i]=1
      is_red[i]=$(( (RANDOM % 100) < RED_PCT ? 1 : 0 ))

      if (( (RANDOM % 100) < 58 )); then
        period_ms[i]="$(rand_range "$FAST_MS_MIN" "$FAST_MS_MAX")"
      else
        period_ms[i]="$(rand_range "$SLOW_MS_MIN" "$SLOW_MS_MAX")"
      fi

      next_ms[i]=$(( t0 + (RANDOM % 700) ))
      state[i]=0
    else
      is_active[i]=0
      is_red[i]=0
      period_ms[i]=0
      next_ms[i]=0
      state[i]=0
    fi
  done

  printf "\033[%d;%dH" "$LINES" 1
}

draw_lamp() {
  i="$1"
  r=$(( i / COLS ))
  c=$(( i % COLS ))

  scr_r=$(( TOP + r + 1 ))
  scr_c=$(( c + 1 ))

  if (( state[i] == 1 )); then
    if (( is_red[i] == 1 )); then
      printf "\033[%d;%dH%b%s%b" "$scr_r" "$scr_c" "$C_RED" "$ON_CHAR" "$C_RST"
    else
      printf "\033[%d;%dH%b%s%b" "$scr_r" "$scr_c" "$C_AMB" "$ON_CHAR" "$C_RST"
    fi
  else
    printf "\033[%d;%dH%b%s%b" "$scr_r" "$scr_c" "$C_DIM" "$DIM_CHAR" "$C_RST"
  fi
}

maybe_resize() {
  local nlines ncols nband ntop nbottom
  read -r nlines ncols nband ntop nbottom < <(compute_geometry)
  if (( nlines != LINES || ncols != COLS || nband != BAND_H || ntop != TOP || nbottom != BOTTOM )); then
    init_band
  fi
}

init_band

while true; do
  maybe_resize

  now="$(now_ms)"
  updates=0

  for ((i=0; i<TOTAL; i++)); do
    (( updates >= MAX_UPDATES_PER_TICK )) && break
    (( is_active[i] == 0 )) && continue

    if (( now >= next_ms[i] )); then
      if (( state[i] == 0 )); then
        state[i]=1
      else
        if (( (RANDOM % 100) < 72 )); then state[i]=0; fi
      fi

      draw_lamp "$i"

      p="${period_ms[i]}"
      jitter=$(( (RANDOM % (p/3 + 1)) - (p/6) ))
      next=$(( now + p + jitter ))
      (( next < now + 10 )) && next=$(( now + 10 ))
      next_ms[i]="$next"

      updates=$((updates + 1))
    fi
  done

  printf "\033[%d;%dH" "$LINES" 1
  sleep "$TICK_SLEEP_S"
done
