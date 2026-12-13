#!/usr/bin/env bash

# Marks the focused window when AeroSpace has it floating or in AeroSpace
# fullscreen. A tiled window, an empty workspace, or an unreachable
# AeroSpace hides the marker. macOS native fullscreen is not reported by
# AeroSpace, so it gets no marker.

source "$CONFIG_DIR/icons.sh"

state=$(aerospace list-windows --focused \
          --format '%{window-layout}|%{window-is-fullscreen}' 2>/dev/null)

case "$state" in
  *'|true')     icon="$WINDOW_FULLSCREEN" ;;
  'floating|'*) icon="$WINDOW_FLOATING" ;;
  *)
    sketchybar --set "$NAME" drawing=off
    exit 0
    ;;
esac

sketchybar --set "$NAME" icon="$icon" drawing=on
