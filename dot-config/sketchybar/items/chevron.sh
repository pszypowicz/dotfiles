#!/usr/bin/env bash

SBAR_ARGS+=(
  --add item chevron left
  --set chevron
        icon="$CHEVRON"
        label.drawing=off
        padding_left=2
        padding_right=2
        icon.padding_left=0
        icon.padding_right=0
  --add item front_app left
  --set front_app icon.drawing=off
                  script="$PLUGIN_DIR/front_app.sh"
                  click_script="$PLUGIN_DIR/front_app_click.sh"
                  popup.align=left
  --subscribe front_app front_app_switched mouse.exited.global

  # Floating or fullscreen marker after the app name. AeroSpace fires
  # aerospace_window_change on focus changes and from the bindings that
  # toggle floating or fullscreen, because those keep the same app focused
  # and so never send front_app_switched.
  --add event aerospace_window_change
  --add item front_app.state left
  --set front_app.state drawing=off
                        label.drawing=off
                        padding_left=0
                        icon.padding_left=0
                        icon.color="$DIM_WHITE"
                        script="$PLUGIN_DIR/front_app_state.sh"
  --subscribe front_app.state aerospace_window_change aerospace_state_change
)
