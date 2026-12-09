#!/usr/bin/env bash
# Claude Code page hook.
#
# Reads the hook JSON payload on stdin and pages the user with a macOS
# notification (via the Pager agent) naming the tmux session/window where
# Claude is waiting. The page is suppressed while that window is in view - the
# current window of a session whose client has terminal focus. Idle pages are
# also held while the session still has background subagents, shell commands
# or monitors running - agents-in-flight.sh tracks those from the Stop hook -
# and dropped when the window was in view at any point after the turn ended.
# Also emits a terminal BEL via the terminalSequence hook field, purely so
# Ghostty bounces the Dock while unfocused (bell-features `attention`); tmux
# forwards bells to attached clients out of the box (monitor-bell on /
# bell-action any are the defaults), so the BEL needs no tmux configuration
# and carries no information.
#
# The stop and prompt events keep the state the idle check reads, as tmux
# options: @claude_turn_end (pane) is the epoch second the last turn ended, and
# @claude_seen_at (window) the last epoch second the window was in view. The
# Stop hook sets @claude_seen_at when the window is in view at turn end, and
# the pane-focus-in hook in tmux.conf sets it whenever the user returns.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: bell.sh --event <notification|idle|stop|prompt>

Claude Code hook script. Reads the hook JSON payload on stdin. The
notification and idle events page the user with a macOS notification naming
the current tmux session/window, and print a terminalSequence BEL for Claude
Code to emit so Ghostty bounces the Dock. The stop and prompt events record
the turn end and whether the window was in view, for the idle check, and
print nothing.

Options:
  --event <kind>   Hook event kind. Required. One of:
                     notification  page unless the window is in view
                                   (wire to Notification permission_prompt
                                   and the other prompts that need an answer)
                     idle          page unless the window was in view since
                                   the turn ended (wire to Notification
                                   idle_prompt)
                     stop          record the turn end (wire to Stop)
                     prompt        clear the turn end (wire to UserPromptSubmit)
  -h, --help       Show this help and exit.

Example:
  bell.sh --event notification   # wired from settings.json hooks
EOF
}

EVENT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --event)
      EVENT="${2:-}"
      shift
      [[ $# -gt 0 ]] && shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "bell.sh: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

case "$EVENT" in
  notification|idle|stop|prompt) ;;
  "")
    echo "bell.sh: --event is required" >&2
    exit 2
    ;;
  *)
    echo "bell.sh: invalid --event: $EVENT (expected notification|idle|stop|prompt)" >&2
    exit 2
    ;;
esac

PAYLOAD="$(cat)"

IN_TMUX=0
if [[ -n "${TMUX:-}" && -n "${TMUX_PANE:-}" ]]; then
  IN_TMUX=1
fi

# True when the window holding $TMUX_PANE is the current window of its
# session and a client attached to that session has terminal focus. tmux
# tracks focus per client from the terminal's focus reports (focus-events on
# in tmux.conf), which also arrive through ssh. A client whose terminal never
# reports focus counts as focused, so for it this is the active-window test.
pane_in_view() {
  local info active session flags
  info="$(tmux display-message -p -t "$TMUX_PANE" '#{window_active} #{session_id}' 2>/dev/null)" || return 1
  read -r active session <<<"$info"
  [[ "$active" == "1" && -n "$session" ]] || return 1
  flags="$(tmux list-clients -t "$session" -F '#{client_flags}' 2>/dev/null)" || return 1
  [[ ",${flags//$'\n'/,}," == *",focused,"* ]]
}

# Record the turn end for the idle check. A prompt clears it, so a turn that
# ends without a Stop hook (an interrupt or an API error) does not inherit the
# previous turn's state. Both events print nothing and exit 0, because the
# output and exit status of a Stop hook can keep Claude from ending its turn.
if [[ "$EVENT" == "stop" || "$EVENT" == "prompt" ]]; then
  if (( IN_TMUX )); then
    if [[ "$EVENT" == "prompt" ]]; then
      tmux set-option -p -u -t "$TMUX_PANE" @claude_turn_end 2>/dev/null || true
    else
      NOW="$(date +%s)"
      tmux set-option -p -t "$TMUX_PANE" @claude_turn_end "$NOW" 2>/dev/null || true
      if pane_in_view; then
        tmux set-option -w -t "$TMUX_PANE" @claude_seen_at "$NOW" 2>/dev/null || true
      fi
    fi
  fi
  exit 0
fi

MSG="$(printf '%s' "$PAYLOAD" | jq -r '.message // empty')"

# Summarize text with the on-device Apple Foundation Model through
# /usr/bin/fm, which ships with macOS 27. The model answers only after
# `sudo fm license` ran once on the machine. Prints nothing on any failure -
# license not agreed, model unavailable, guardrail refusal, timeout - so
# callers degrade to clipping instead of losing the page.
summarize() {
  command -v fm >/dev/null || return 1
  command -v timeout >/dev/null || return 1
  printf '%s' "$1" \
    | timeout 10 fm respond --no-stream --greedy \
        --guardrails permissive-content-transformations \
        --instructions 'You summarize text for a one-line notification. Reply with one plain-text sentence of at most 120 characters stating the key outcome or question. Output only the sentence, with no quotes and no preamble.' \
        2>/dev/null \
    | jq -Rrs 'gsub("\\s+"; " ") | rtrimstr(" ") | .[0:150]'
}

# True when fm is installed but the Apple Foundation Models terms are not
# agreed on this machine - the one summarize failure a single command fixes.
# `fm license --status` reports "Agreed to license ..." once they are.
fm_unlicensed() {
  command -v fm >/dev/null || return 1
  local status
  status="$(fm license --status 2>&1 || true)"
  [[ "$status" != *"Agreed to license"* ]]
}

# Hold the idle page while this session has background subagents, shell
# commands or monitors in flight. Claude Code wakes the main thread when they finish, so
# the user has nothing to act on yet, and the page after that wake-up carries
# the result. agents-in-flight.sh (Stop hook) keeps the count in a
# per-session file. A missing file means none. The BEL is skipped as well,
# because the Dock bounce would be the same false alarm.
if [[ "$EVENT" == "idle" ]]; then
  SESSION_ID="$(printf '%s' "$PAYLOAD" | jq -r '.session_id // empty')"
  STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/claude-pager/$SESSION_ID"
  if [[ -n "$SESSION_ID" && -f "$STATE_FILE" ]]; then
    IN_FLIGHT="$(head -n 1 "$STATE_FILE" 2>/dev/null || true)"
    if [[ "$IN_FLIGHT" =~ ^[0-9]+$ ]] && (( IN_FLIGHT > 0 )); then
      exit 0
    fi
  fi
fi

IN_VIEW=0
if (( IN_TMUX )) && pane_in_view; then
  IN_VIEW=1
fi

# Drop the idle page, the BEL and the summary when the user has already seen
# the finished turn. Claude Code sends idle_prompt only after the prompt has
# sat idle for messageIdleNotifThresholdMs (60 s by default), so the window
# being out of view at that moment does not mean the user missed the turn
# end. They saw it when the window is in view now, or was in view at any
# point since the turn ended (@claude_seen_at no older than @claude_turn_end).
if [[ "$EVENT" == "idle" ]] && (( IN_TMUX )); then
  if (( IN_VIEW )); then
    exit 0
  fi
  TURN_END="$(tmux show-options -pqv -t "$TMUX_PANE" @claude_turn_end 2>/dev/null || true)"
  SEEN_AT="$(tmux show-options -wqv -t "$TMUX_PANE" @claude_seen_at 2>/dev/null || true)"
  if [[ "$TURN_END" =~ ^[0-9]+$ && "$SEEN_AT" =~ ^[0-9]+$ ]] && (( SEEN_AT >= TURN_END )); then
    exit 0
  fi
fi

# For idle pages, prefer Claude's last reply over the generic "waiting for
# your input" message - with several sessions running, it tells which one is
# worth visiting first. Replies that fit the ~150-char notification budget
# pass through untouched; longer ones are summarized on-device. The page
# must still fire when summarization is impossible, so every failure path
# falls back to a bare clip (and ultimately to the payload .message). The one
# exception is an unagreed fm license: that page carries the fix instead,
# because the user can apply it in a minute and every long reply hits it.
# Outside tmux no page goes out, so there is nothing to summarize.
if [[ "$EVENT" == "idle" ]] && (( IN_TMUX )); then
  TRANSCRIPT="$(printf '%s' "$PAYLOAD" | jq -r '.transcript_path // empty')"
  if [[ -n "$TRANSCRIPT" && -f "$TRANSCRIPT" ]]; then
    EXCERPT="$(tail -n 200 "$TRANSCRIPT" \
      | jq -rs '[.[] | select(.type=="assistant") | .message.content[]? | select(.type=="text") | .text]
                | last // empty | gsub("\\s+"; " ") | .[0:4000]' 2>/dev/null || true)"
    if [[ -n "$EXCERPT" ]]; then
      if (( ${#EXCERPT} <= 150 )); then
        MSG="$EXCERPT"
      else
        MSG="${EXCERPT:0:150}"
        SUMMARY="$(summarize "$EXCERPT" || true)"
        if [[ -n "$SUMMARY" ]]; then
          MSG="$SUMMARY"
        elif fm_unlicensed; then
          MSG="Summaries are off. Run 'sudo fm license' in a terminal to agree to the Apple Foundation Models terms."
        fi
      fi
    fi
  fi
fi

# Post the page through the Pager agent (github.com/pszypowicz/pager): a
# notification owned by Pager (not Script Editor) whose click focuses the tmux
# window that paged, and which the tmux focus hooks clear with
# `pager remove --key <window_id>` when the user returns to that window.
# Suppress it while the window is in view (pane_in_view): the user then sees
# Claude waiting. Background windows, detached sessions and sessions whose
# terminal is not the focused app page. `pager post` runs in the background
# so a slow post can't stall the hook past its timeout or delay the BEL.
#
# --key is #{window_id}: server-unique and stable across renumber-windows, so
# the dismiss hook still matches the page after indices reshuffle. The subtitle
# carries the human-readable #{session_name} / window #{window_index}.
# #{session_name} can contain spaces, so it is read last.
#
# PAGE_SOUND must be a basename from /System/Library/Sounds (or
# ~/Library/Sounds); Funk.aiff is the system's default alert sound (shown
# as "Boop" in Sound settings). Empty means silent.
PAGE_SOUND="Funk"
if (( IN_TMUX && ! IN_VIEW )); then
  INFO="$(tmux display-message -p -t "$TMUX_PANE" '#{window_index} #{window_id} #{session_id} #{session_name}' 2>/dev/null || true)"
  read -r WINDOW WINDOW_ID SESSION_ID SESSION <<<"$INFO"
  if [[ -n "$SESSION" && -n "$WINDOW" ]]; then
    if [[ -z "$MSG" ]]; then
      MSG="$(tmux display-message -p -t "$TMUX_PANE" '#{pane_title}' 2>/dev/null || true)"
    fi
    pager post \
      --key "$WINDOW_ID" \
      --title "Claude needs you" \
      --subtitle "$SESSION / window $WINDOW" \
      --body "$MSG" \
      --sound "$PAGE_SOUND" \
      --session-id "$SESSION_ID" \
      --window-id "$WINDOW_ID" &
  fi
fi

# Print the terminalSequence payload: a single BEL. jq escapes the control
# byte to a valid \uXXXX sequence so the JSON is well-formed.
printf '\007' | jq -Rsc '{terminalSequence: .}'
