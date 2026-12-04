#!/usr/bin/env bash
# Claude Code statusLine command
# Receives JSON on stdin and publishes the project folder, the active model, the
# effort level and the context window fill as tmux pane options for the
# window-name format.
# No stdout - usage is shown by the SketchyBar widget, and by the tmux status
# line for a client that connected over ssh.
#
# Neither of those reads its rate limits from here. The payload reports what one
# session last saw, which can lag behind the account or leave a window out
# entirely, and every session would write the same file. fetch-usage.sh owns
# that cache instead and reads the account numbers from the usage endpoint.

INPUT=$(cat)

# Publish the project folder, the active model, the context window fill, and the
# effort level as pane-scoped user options. The automatic-rename-format in
# tmux.conf surfaces them in the window name, which set-titles carries into the
# terminal title.
if [[ -n "$TMUX_PANE" ]]; then
  # Resuming a session from another directory leaves workspace.project_dir
  # pointing at the launch directory, and the pane working directory follows the
  # launch too. The transcript stays filed under the project that owns the
  # session, so its first recorded working directory names that project.
  TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // empty')
  PROJECT=""
  if [[ -r "$TRANSCRIPT" ]]; then
    PROJECT=$(head -n 50 "$TRANSCRIPT" | jq -r 'select(.cwd) | .cwd' 2>/dev/null | head -1)
  fi
  if [[ -z "$PROJECT" ]]; then
    PROJECT=$(echo "$INPUT" | jq -r '.workspace.project_dir // .cwd // empty')
  fi

  # tmux builds automatic-rename-format with no session in scope, which leaves
  # #{session_name} empty there. Compare here instead, and blank the folder when
  # it repeats the session name that set-titles-string prints already.
  DIR=""
  if [[ -n "$PROJECT" ]]; then
    DIR=$(basename "$PROJECT")
    if [[ "$DIR" == "$(tmux display-message -p -t "$TMUX_PANE" '#{session_name}')" ]]; then
      DIR=""
    fi
  fi
  tmux set-option -p -t "$TMUX_PANE" @claude_dir "$DIR"

  # The payload's model object always reflects the ACTIVE model, including after
  # a mid-session switch. The PostModelSwitch hook in settings.json pushes the
  # raw model ID the moment a switch happens; this refresh then replaces it with
  # the display name.
  #
  # The display name can carry a trailing variant note in parentheses, such as
  # the context window size. The window name only needs the model, so drop it.
  MODEL=$(echo "$INPUT" | jq -r '.model.display_name // empty | sub(" *\\([^)]*\\)$"; "")')
  if [[ -n "$MODEL" ]]; then
    tmux set-option -p -t "$TMUX_PANE" @claude_model "$MODEL"
  fi

  # The payload reports the window size for every model, so the display name
  # does not have to carry it. Sizes print as "1M" or "200k", and the fill joins
  # them as "C:1M:5%".
  #
  # The fill is total_input_tokens as a share of that size. The payload's
  # used_percentage measures against the auto-compact window, which can be
  # smaller than the size the label names.
  #
  # The percent sign is part of the value. A tmux #{?...} conditional reads a
  # bare "0" as false, which would hide the number on a fresh session. The fill
  # is absent until the first assistant reply sets a token count.
  CONTEXT=$(echo "$INPUT" | jq -r '
    .context_window.context_window_size as $size
    | .context_window.total_input_tokens as $used
    | [ (if $size == null then empty
         elif $size >= 1000000 then "C:" + ($size / 1000000 | tostring) + "M"
         elif $size >= 1000 then "C:" + ($size / 1000 | round | tostring) + "k"
         else "C:" + ($size | tostring) end),
        (if ($size // 0) > 0 and ($used // 0) > 0
         then ($used * 100 / $size | round | tostring) + "%"
         else empty end) ]
    | join(":")')
  tmux set-option -p -t "$TMUX_PANE" @claude_context "$CONTEXT"

  # The payload carries effort.level only for models that support effort.
  # Abbreviate it as "E:L", "E:M", "E:H", "E:XH", or "E:MAX" to keep the window
  # name short, and blank it for models without effort.
  EFFORT=$(echo "$INPUT" | jq -r '
    .effort.level // empty
    | ({low: "L", medium: "M", high: "H", xhigh: "XH", max: "MAX"}[.] // ascii_upcase)
    | "E:" + .')
  tmux set-option -p -t "$TMUX_PANE" @claude_effort "$EFFORT"
fi
