---
name: claude-code-update
description: >-
  Check whether the Claude Code CLI is out of date, read the changelog between
  the last-analyzed version (the exact pin in the dotfiles bootstrap) and the
  latest through the lens of this user's dotfiles, and (on approval) apply
  beneficial config changes, update the CLI, bump the bootstrap pin, and
  commit and push the result to main. Use
  when the user says "update Claude Code", "check for a new Claude Code version",
  "is there a newer claude-code", "what changed in Claude Code", "review the
  Claude Code changelog", "should I update claude", or mentions
  "npm install @anthropic-ai/claude-code". This is about the Claude Code CLI
  tool itself - NOT the Claude API, the Anthropic SDK, or model selection.
allowed-tools:
  - Bash(*claude-changelog-diff.sh*)
  - Bash(ls *)
  - Bash(claude --version)
  - Bash(npm view *)
  - Bash(npm install -g --allow-scripts=@anthropic-ai/claude-code @anthropic-ai/claude-code@*)
---

# Claude Code update review

Turn "is there a new Claude Code, and does it change anything I care about?" into
one pass: detect versions, diff the changelog, map each entry onto this user's
dotfiles, summarize, apply approved config changes, update the CLI, bump the
bootstrap pin, then offer to commit and push.

The main repo's `bootstrap` pins the exact `@anthropic-ai/claude-code@X.Y.Z`
version whose changelog was last analyzed against the dotfiles. The pin is
git-synced, so it stays authoritative across machines: the changelog diff always
runs from the pin (not from the installed CLI, which may have been updated on
another laptop), and every update bumps the pin to the newly analyzed version.

The user runs with auto-updates off (`DISABLE_UPDATES=1`), so updates go through
`npm install -g` - the same channel `bootstrap` uses - never `claude update`.

## Repos this skill reasons about

- Main (public): `~/Developer/github.com/pszypowicz/dotfiles`
- Overlays (private): anything matching `~/Developer/github.com/pszypowicz/dotfiles-*`

Discover overlays with a glob each run rather than hardcoding names, so a new
overlay is picked up automatically:

```bash
ls -d ~/Developer/github.com/pszypowicz/dotfiles ~/Developer/github.com/pszypowicz/dotfiles-* 2>/dev/null
```

Respect the privacy boundary: public content never moves into the public repo
from an overlay, and overlay-specific changes land in the overlay, not the main
repo.

## Workflow

### 1. Detect and diff

First record which files are already modified in each repo, so step 8 can keep
that work out of its commits:

```bash
git -C <repo> status --short
```

Then run the bundled script (it resolves the bootstrap pin, installed, and latest
versions on its own):

```bash
SKILL_DIR="$(dirname "$0")"  # the skill's own directory
"$SKILL_DIR/scripts/claude-changelog-diff.sh"
```

Resolve the script path relative to this SKILL.md (it lives at
`scripts/claude-changelog-diff.sh` beside this file). Run `--help` if you need
the interface.

The header shows the diff range (pin -> latest), where `--from` came from, and
the installed CLI version. Branch on the output:

- **"Already analyzed up to X; nothing new."** - the pin is at the latest
  release. Check the `Installed:` line: if the installed CLI matches, say so
  and stop; if it is older (this laptop lagged while another one analyzed and
  bumped the pin), skip the analysis and go straight to the update proposal
  (step 6) - the changelog for that range was already reviewed.
- **Network failure** (non-zero exit, "failed to fetch changelog") - report it,
  then ask whether to retry or skip the analysis and go straight to the update
  proposal (step 6). Do not silently proceed as if there were no changes.
- **A slice of `## X.Y.Z` sections** - capture it and continue. If every section
  is only "Bug fixes and reliability improvements", say that plainly: there's
  nothing to map, so skip steps 2-4 and go to the update proposal. If the
  installed CLI is ahead of the pin (someone ran a bare npm update elsewhere),
  the slice still covers that skipped range - analyze all of it.

### 2. Load dotfiles context

Read only the touchpoints a CLI changelog can actually affect, across the main
repo and every overlay found in step 1. Under each repo's `dot-config/`:

- `claude/settings.json` - the `env` block, `hooks`, `statusLine`,
  `enabledPlugins`, `extraKnownMarketplaces`, permissions/sandbox.
- `claude/hooks/bell.sh`, `claude/hooks/agents-in-flight.sh`,
  `claude/hooks/ssh-context.sh`, and `claude/statusline.sh` - these parse hook
  and status-line JSON payloads (`agents-in-flight.sh` reads `background_tasks`
  from the Stop payload, and `ssh-context.sh` returns
  `hookSpecificOutput.additionalContext` from SessionStart and
  UserPromptSubmit), so payload-schema changes can break them.
- `tmux/tmux.conf` - the `automatic-rename-format` block; it relies on the pane
  title Claude Code sets via OSC 2 and on `@claude_model` from the statusline.
- the repo's `dot-local/bin/,cr` and `dot-local/bin/claude-session-preview` -
  the session picker; they parse the session-file schema and the project-dir
  naming.
- `zsh/dot-zshenv` - `CLAUDE_CONFIG_DIR` and related exports.
- the repo's `bootstrap` - the `npm install -g @anthropic-ai/claude-code@X.Y.Z`
  line; its exact pin is the last-analyzed marker this skill reads and bumps.
- an overlay's `claude/CLAUDE.private.md` or `claude/commands/` only when a
  changelog entry plausibly touches them.

### 3. Map each entry to this setup

For every non-trivial changelog bullet, classify it and decide if it matters here:

| Kind                                   | What to check in the dotfiles                                                                                                                      |
| -------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| New/renamed **env var**                | Is it in the `settings.json` `env` block already? Would setting it help (or does the user's stance - e.g. telemetry off, updates off - mean skip)? |
| New/changed **settings key**           | Belongs in `settings.json`. Does the user have an equivalent? Is the default fine?                                                                 |
| New/changed **hook event or payload**  | Does `bell.sh` / `statusline.sh` rely on the old shape? Could a new event improve them?                                                            |
| New/changed **CLI flag or subcommand** | Do the `,cr` / `,cs` pickers pass it? They only call `claude --resume`.                                                                            |
| New **feature**                        | Could a hook, the statusline, or a completion now exploit it?                                                                                      |
| Bugfix / internal                      | Informational - no action.                                                                                                                         |

For each entry that matters, note: the exact file it touches, whether it is
already configured, and whether adopting it is a **clear win**, **optional**, or
**N/A for this setup** (with the reason - e.g. "user runs telemetry off").

### 4. Summarize

Present two buckets, relevant first:

- **Relevant to your setup** - one line per item: what changed, which file,
  current state, and a concrete proposed edit.
- **Informational / no action** - terse; collapse pure bugfixes into a count.

Be honest when the answer is "nothing here affects you" - that's the common case
and worth saying clearly rather than padding.

### 5. Apply approved config changes

For each proposed edit, confirm with the user first, then make it in the correct
repo (main vs the right overlay). Edits follow the user's house rules: ASCII only,
no em dashes, en dashes, double hyphens, or spaced hyphens as prose punctuation,
no attribution/AI mentions, and new
env keys go inside the existing `settings.json` `env` block matching its style.

After edits, note whether a re-stow is needed (step 7).

### 6. Update the CLI and bump the pin (last, on approval)

Do this last so any new env var or setting the new version expects is already in
place. Propose and, on confirmation, do both:

1. Install the exact version the analysis covered (the `--to` from step 1), not
   `@latest` - a release published mid-session would otherwise install
   unanalyzed. Pass `--allow-scripts=@anthropic-ai/claude-code`, the same flag
   `bootstrap` uses, so npm runs the package's postinstall that places the native
   binary over its stub; without it npm skips the postinstall and prints an
   allow-scripts warning:

   ```bash
   npm install -g --allow-scripts=@anthropic-ai/claude-code @anthropic-ai/claude-code@<to>
   claude --version
   ```

2. Edit the main repo's `bootstrap` to pin the same version on its
   `@anthropic-ai/claude-code@X.Y.Z` line, marking the changelog as analyzed
   up to `<to>`.

If the user declines the CLI update but the analysis (and any config edits) went
through, still offer the pin bump on its own - the pin marks the dotfiles
analysis state, not this machine's install state.

The target version is typically ahead of the `stable` dist-tag (the script's
header shows the gap) - acknowledge that gap as expected and move on; do not
recommend switching to the stable channel. The running Claude Code session keeps
the old binary until it restarts - say so.

### 7. Re-stow reminder

Edits to files already symlinked into `~/.config/claude` take effect
immediately. Brand-new tracked files (including this skill on first install) need
a re-stow to create their symlinks:

```bash
stow -d ~/Developer/github.com/pszypowicz -t ~ dotfiles --dotfiles --restow --no-folding
```

### 8. Offer to commit and push

These repos commit straight to `main`, and the pin bump only reaches other
machines once it is pushed. So when this run changed any tracked file, offer to
commit and push the changes to `main`.

Plan the commits per repo:

- Include only files this run edited. Leave out any file the step 1 snapshot
  showed as modified, because it holds the user's own uncommitted work. Name it
  in the offer so the user can commit it themselves.
- Make one commit per approved config change, in the repo's style: a short
  imperative subject and, when the reason isn't clear from the diff, a body
  that names the changelog entry it adopts.
- Put the pin bump last, in its own commit with the subject
  `Pin claude-code <to>` and no body, like the earlier pin commits.
- The house rules apply to every message, and a commit in the public repo never
  mentions overlay content.

Show the plan (repo, files, and the full message of each commit) and ask once. A
yes covers committing and pushing everything in the plan. If the user declines,
leave the changes uncommitted and remind them that other machines keep diffing
from the old pin until the bump is pushed.

On a yes, for each repo:

1. Check that it is on `main` tracking `origin/main`. On any other branch,
   commit nothing in that repo and ask.
2. Make each planned commit with explicit paths, so anything the user already
   staged stays out. A new file needs `git -C <repo> add <path>` first. Drop the
   second `-m` when the commit has no body:

   ```bash
   git -C <repo> commit -m '<subject>' -m '<body>' -- <paths>
   ```

3. Bring in commits pushed from other machines, then push:

   ```bash
   git -C <repo> pull --rebase --autostash
   git -C <repo> push origin main
   ```

   Never force-push and never pass `--no-verify`. If the rebase stops on a
   conflict, or the push is rejected or prints a rule-bypass warning, stop and
   report it. Don't retry with other flags.

Finish by reporting the pushed commits per repo.

## Boundaries

Read-only except for four things, each gated on explicit confirmation: the
approved `settings.json`/dotfiles edits, the `npm install` update, the
`bootstrap` pin bump, and committing and pushing those changes to `main`.
Version checks, the changelog fetch, the step 1 `git status` snapshot, and all
file reads never mutate anything.
