#!/usr/bin/env bash

BAR_PID="$1"
SHOW_EDGE=2
HIDE_EDGE=42
VISIBLE=0

polybar_cmd() {
  if [[ -n "$BAR_PID" ]]; then
    polybar-msg -p "$BAR_PID" cmd "$1" >/dev/null 2>&1
  else
    polybar-msg cmd "$1" >/dev/null 2>&1
  fi
}

raise_bar() {
  xdotool search --class polybar windowraise >/dev/null 2>&1
}

while true; do
  Y=$(xdotool getmouselocation --shell 2>/dev/null |
    awk -F= '$1 == "Y" {print $2}')

  if [[ "$Y" =~ ^[0-9]+$ ]]; then
    if ((Y <= SHOW_EDGE && VISIBLE == 0)); then
      if polybar_cmd show; then
        raise_bar
        VISIBLE=1
      fi
    elif ((Y <= HIDE_EDGE && VISIBLE == 1)); then
      raise_bar
    elif ((Y > HIDE_EDGE && VISIBLE == 1)); then
      polybar_cmd hide && VISIBLE=0
    fi
  fi

  sleep 0.1
done
