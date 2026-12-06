#!/usr/bin/env bash

# Kill previous instances
killall -q polybar
pkill -f '[h]over-toggle.sh'

# Wait for Polybar to exit
while pgrep -u "$UID" -x polybar >/dev/null; do
  sleep 0.2
done

# Launch Polybar
polybar main >>/tmp/polybar.log 2>&1 &
BAR_PID=$!

# Wait for IPC to become available and hide initially
for _ in {1..30}; do
  if polybar-msg -p "$BAR_PID" cmd hide >/dev/null 2>&1; then
    break
  fi
  sleep 0.1
done

# Start hover detector
~/.config/polybar/hover-toggle.sh "$BAR_PID" >/dev/null 2>&1 &
disown
