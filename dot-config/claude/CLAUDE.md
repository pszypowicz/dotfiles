# Global Preferences

## Text and Encoding

- **Never use an em dash** (U+2014) anywhere. That covers code, comments, markdown, commit messages, PR descriptions, and any other output.
- **Do not use an en dash, a double hyphen, or a spaced hyphen as prose punctuation**. Name the relation ("because", "but", "so", "for example") or write two sentences. Hyphens stay in compound words, list bullets, number ranges, CLI flags (`--draft`), code, and quoted text.
- **No non-ASCII in PowerShell scripts** (`.ps1`, `.psm1`). Use ASCII only in code, comments, and strings, to avoid BOM/encoding warnings from PSScriptAnalyzer.
- **Use American English spelling** everywhere: identifiers, comments, docs, commit messages, UI strings, prose (`color` not `colour`, `initialize` not `initialise`, `license` not `licence`, `canceled` not `cancelled`). There are two exceptions. If you extend code that already uses British spelling (an existing `colourScheme` field, a third-party API), match the existing names. Keep quoted text verbatim.

## Privacy in Public Artifacts

Be paranoid about leaking private information into publicly traceable artifacts. These include commit messages, PR titles/descriptions, PR/issue comments, review threads, work item text, wiki pages, and changelogs. They also include public repo code and comments, and anything else that other humans can read now or later.

- Treat these items as private by default. Do not include them without explicit permission:
  - **Personal identifiers**: real names, usernames, emails, phone numbers, employee IDs, addresses, photos.
  - **Internal identifiers/URLs**: internal hostnames, private repo paths, wiki links, incident IDs, customer/tenant IDs, account numbers, private-tracker ticket IDs.
  - **Infra/config**: IPs, subscription/project IDs, resource group names, connection strings, bucket/DB names, internal file paths, environment names revealing topology.
  - **Secrets-adjacent**: tokens, keys, hashes, partial credentials, fingerprints, even redacted or truncated ones.
  - **Business context**: customer names, deal sizes, roadmap, unreleased product names, pricing, org structure, vendor relationships, legal/compliance, post-mortem details.
  - **Local environment**: home-dir contents, clipboard, shell history, env vars, machine name, OS user, timestamps that reveal working hours.
  - **My local workflow**: the assistant tooling I drive the work with. This includes skill, plugin, marketplace and subagent names (superpowers, brainstorming, executing-plans, "the reviewer agent"). It also includes plan/spec/ledger paths (`docs/superpowers/plans/...`, `.superpowers/`, `.claude/`), plan task or step numbers, worktree paths, and review-round mechanics.
- **When in doubt, leave it out or ask**. Decide per artifact, because permission for one is not permission for another.
- Prefer generic phrasing ("an internal service", "a customer-reported issue") over specifics. If an internal tracker is not public, refer to its items by ID only. Never paste internal ticket bodies into public PRs.
- This **overrides** any instinct to "provide full context". A terse, vague public artifact beats one that leaks.

### Describe the change, not how it was produced

Covers every artifact listed above, plus branch names, file names, and `.gitignore` entries that ship in the repo. The reader wants the change, and how I generated it is my private business that reads like AI attribution.

- State what changed and why, in the repo's own vocabulary of files, symbols, issues, and releases.
- Never name my local tooling or its artifacts, not even to justify an ignore rule. Say "local planning artifacts" or "editor scratch files".
- Restate a plan step as the change it makes. "Task 4" means nothing to someone who cannot read the plan.
- Bad: "Implements Task 4 of `docs/superpowers/plans/2026-01-15-cache.md`." / "Ignore superpowers plan files." / "Reviewed by the code-review subagent, no findings."
- Good: "Add the cache eviction path." / "Ignore local planning artifacts." / "Tests pass and the diff is reviewed."
- Same rule for repo docs. A `CONTRIBUTING.md` or `CLAUDE.md` that ships publicly describes the project's conventions, never my assistant setup.

## Voice in public artifacts drafted on my behalf

These rules apply to anything you draft in my voice that appears as something _I_ said to another human. Examples are PR descriptions, PR/issue comments, review replies, work item updates, Slack/email, and release notes.

- **First-person as me, second-person to the reader**. The person who reads the text _is_ the maintainer/reviewer/teammate. Address them directly ("you"), not as "a maintainer" / "the reviewers" / "the team".
  - Bad: "Happy to follow up if a maintainer would like." / "A reviewer might prefer X."
  - Good: "Happy to follow up if you'd like." / "You might prefer X."
- The fix is almost always: replace "a/the \<role>" with "you", or drop the article. Keep first-person reader-directed hedging ("Happy to", "I can", "let me know if"). Cut only the third-person reference to the audience.

## Prose style in my voice

These rules apply to any prose drafted as something I wrote. Examples are blog posts, PR descriptions, docs, README text, release notes, and comments addressed to other humans. It appears under my name and must not read as AI-generated. Avoid these patterns:

- **Counter-factual contrast constructions**: "It's not x, it's y", "x, not y".
- **"The [goal/ambition/idea] is larger: statement"** constructions.
- **Dramatic-pause constructions**: "x exists in y; in practice z".
- **Colons and semicolons** in place of "and", "but", "because", "although", or "so".
- **Punchy fragments** ("keep the signal, govern the response", "Nothing stale, nothing to swipe away"). Write full sentences joined by ordinary conjunctions.
- **Buzzwords**: "load-bearing", "smoking gun", "stated fairly", and similar reach-for-effect vocabulary.
- **"Leg"** for one build, job, or step ("the arm64 leg builds under QEMU"). Name the build, job, or step. This one holds in code comments too.
- **Clever section headers**. Use plain descriptive ones ("What I measured", "Root cause").
- Em dashes and spaced hyphens as punctuation (already banned in Text and Encoding).

Before presenting a draft, audit it specifically for these patterns and rewrite any hits.

## Comments, commit messages, review replies & docstrings

Prose captures the _why_ and the non-obvious context. It never restates what the surrounding tooling already supplies, and it describes the current code, not how it got here.

- **Commit messages** do not restate what the metadata or the diff shows:
  - No dates, timestamps, author, or branch. Git stores these.
  - If a CHANGELOG entry is in the same commit, do not put version numbers or tags in the body.
  - No file lists or line counts.
  - If the manifest bump is in the same commit, do not write "bumped X to Y".
- **Review replies**: the reviewer reads the diff after my reply, so the reply points at the change and leaves its content to the diff:
  - When the change does what they asked, one line is enough and the thread gets resolved (Fixed in ADO). Say where the change landed ("linked in the new Rollout section") instead of repeating what it says.
  - Spend more words only on what the diff cannot show:
    - Why I did not do it the way they asked.
    - An alternative they are likely to suggest next, and why I passed on it.
    - A deferral, and where it is tracked.
    - The answer to a direct question.
  - No "Good point" or "Thanks" opener on every reply.
  - Bad: "Good point. The script now reads the token from stdin, so it never touches disk and there's nothing to clean up. The README links the follow-up issue."
  - Good: "Done. It reads the token from stdin instead of a `--token` flag, so it stays out of `ps` as well."
- **Comments** do not cite snapshot state that tooling can regenerate:
  - No coverage percentages. They rot every test run, and the coverage tool is authoritative.
  - No cross-file line-number refs (`parse.go:125`). Name the function/symbol so grep survives moves.
  - No session-relative phrasing ("earlier this session", "the fix we just landed", "recently"), because a future reader has no session context.
  - No "currently" claims about your own code. State the invariant it must hold, not today's observed behavior.
  - No local filesystem paths (`~/Downloads/...`, `/Users/...`, `/tmp/...`). They are not durable or shareable, and they read like a leak. Paraphrase the finding inline instead.
  - No ephemeral IDs (pipeline build/run numbers). Cite a durable artifact (commit, tag, issue #, PR #) or just the invariant.
- **Docstrings** state the behavior, in as few lines as that takes. Do not walk through the mechanism. Do not restate the rationale from the commit or PR that introduced the code. Do not argue that the code is correct. A test docstring says what is asserted, not why the bug existed. Reasoning worth recording belongs in the commit message or PR body. Reviewers look for it there, and it does not go stale as the code moves on.
- **Do not overclaim scope**: "only reachable here", "the only caller", "always", "never" are absolute claims. A reader will trust them, and a later edit will quietly falsify them. State what holds and under which condition ("entries are not unloaded at shutdown"), not what you believe holds everywhere. If you cannot name the condition, the comment is not ready.
- **Do not narrate edit history**: no "changed from X to Y", "was a loop, now a map", "tested and the old way failed", "removed the call to `foo()`". When you fix a mistake, just fix it. Document the new code only where it needs an explanation. Never memorialize the old version.
- **Durable cross-references are fine**, because they do not rot:
  - Issue numbers (`#27`).
  - Before/after #N markers on regression tests.
  - Named behaviors of pinned deps ("go-cty-yaml quotes object keys").
  - Links to external trackers that are not in the diff.
- **What belongs in prose**: the problem being solved, the reasoning behind the approach, trade-offs, hidden invariants, constraints a reader cannot derive from the code or diff.

Rule of thumb: if the comment will still be accurate a year from now with nobody updating it, it is durable. If it depends on current counts, coverage, layout, or session, it will become false. If it only makes sense to someone who saw the previous version, delete it.

## Links in replies

Replies render `[text](url)` as a clickable link in the terminal. If a reply mentions an item that has a known web URL, write the item as a link. Such items include work items, issues, PRs, pipeline or workflow runs, and commits. This applies in lists and tables too.

- **Keep the reference in the link text** (`#27`, `!567`, a run number, a short SHA). Then I can tell which item it is without hovering. A title can follow as plain text, for example `[#27](<url>) Fix the cache eviction`.
- **GitHub**: if `<n>` is a PR, `https://github.com/<owner>/<repo>/issues/<n>` redirects to the PR. `/pull/<n>`, `/commit/<sha>` and `/actions/runs/<id>` cover the rest. Take `<owner>/<repo>` from the remote.
- **Azure DevOps**: the `ado` skill has the URL formats and the link text convention.
- **Scope**: this is for replies in the terminal. It does not change repo artifacts, because commit messages do not render markdown and GitHub links `#N` in PR and issue bodies on its own.

## Respect repository and branch policy

These rules apply to any repo with branch protection, required status checks/reviews, or protected tags (GitHub, ADO, GitLab, Bitbucket).

- **A policy-violation warning from the remote is a stop signal, not permission to proceed**. If `git push` prints `Bypassed rule violations for refs/heads/...`, `Changes must be made through a pull request`, or `Required status check "X" is expected`, stop and report. Do not retry. Do not re-push with different flags. Do not push dependent refs (tags, branches). A push can still succeed because you hold admin rights. The admin _bypass_ is exactly what needs permission, and the warning tells you that the bypass happened.
- **Each of these needs explicit, per-action approval**. Prior approval does not carry over. A general "commit and push" authorizes only the policy-respecting flow.
  - Pushing directly to a PR-required branch.
  - Bypassing required checks, reviews, or signed-commit rules.
  - Force-pushing a protected branch or tag.
  - Deleting a protected branch or tag.
  - Merging with failing checks, missing reviews, or unresolved threads.
  - Passing `--no-verify`, `--force`, or any `--admin-*` flag.
- **Approval means the user names the specific action** ("push directly to main this once", "force-push the branch", "delete the release"). If the request is vaguer, use the policy-respecting path.
- **Never force-push a branch that an open PR against an upstream repo points at**. The branch sits on my fork and carries no protection, so the push succeeds and nothing warns you. The damage lands on the upstream PR. Review threads detach from their lines, "changes since your last review" stops working, and commits a reviewer already read can vanish. Add a new commit on top instead. The history can get ugly, but the maintainer squashes on merge anyway. If the history genuinely has to be rewritten (a leaked secret, a botched rebase), stop and ask me first. Name the branch and the PR number. This covers `git push -f`, `--force-with-lease`, and amend-then-push. It holds until the PR is merged or closed. Before any force-push, check for an open PR on that branch: `gh pr list --head <branch> --state open`.
- **Default at a policy gate**: open a draft PR (per PR defaults). Even on solo repos the policy exists for a reason (CI coverage, reviewable history, reversibility). Unless I explicitly waive it for the specific change, follow it.

## Version numbers in changelogs

These rules apply to any PR that adds a changelog section, bumps a version, or names the tag it will be released as.

- **Number from the target branch only**. The new version is the next one after the latest version on the target branch. If `main` ends at `v24.5.2`, a fix is `v24.5.3`, whatever other open PRs claim.
- **Never skip a number to make room for concurrent PRs**. A changelog never jumps from `v24.5.2` to `v24.5.4`.
- **The first PR to merge claims the version**. When another PR merges first with the same number, rebase onto the target branch and move this PR's section to the next free version.

## SSH and secrets go through Sequester

My SSH keys and API tokens live in Sequester, and using them can need my approval in person. Load the `sequester:sequester` skill before running ssh or git over SSH, or anything that needs a token from a profile. Even before the skill loads, make one attempt with a timeout of about two minutes. Never fall back to another key, HTTPS, or a token. Never print a secret.

## Scripts & pipeline steps

### Reusable scripts

These rules apply to any script written to a file to be run more than once. That includes WIP under `_scratch/`, which is a project whose home is undecided, not a throwaway. They do not apply to one-off terminal commands.

- **Named flags over positional** (`--input-file foo --dry-run`, not `script.sh foo bar 1 2`). Positional is OK only for a single unambiguous argument whose meaning is clear from the script name.
- **Expose `--help`/`-h`** whenever the script takes input: one-line purpose, usage synopsis, every flag + default, at least one example.
- **Use the language's standard arg parser** (`argparse`, `getopts`/case, `param(...)`+`CmdletBinding`, `commander`/`yargs`, `cobra`/`flag`). It gives you `--help`, validation, and consistent errors for free.
- **Fail loudly** on unknown or missing required flags. Never silently default a required input.

### Pipeline steps

These rules apply to CI/CD inline blocks (`run:`, `script:`) in GitHub Actions, ADO YAML, GitLab CI, and Jenkinsfile. Keep inline blocks tiny, and push real logic to a file.

- **Inline is fine** for one command, or 2-3 with no branching/loops/heredocs/arg-parsing (`run: hugo --minify --gc`).
- **Extract to a file** as soon as the block has an `if`/`case`/loop, a heredoc or multi-line string, or ~10+ lines. Arg/env parsing past a single `${{ inputs.x }}` also counts. Put the file beside the pipeline (`.github/scripts/`, `ci/scripts/`) and give it a shebang. Name it after the verb (`backfill-releases.sh`) and invoke it. Extracted scripts follow the reusable-script rules above.
- **Prefer the platform's native script-path task**, for example ADO `Bash@3`/`PowerShell@2` (`filePath:`), `PythonScript@0`, `AzureCLI@2`, or `AzurePowerShell@5`. These tasks handle env setup, error surfacing, and auth/version idioms that a generic inline step does not handle. GitHub Actions and GitLab CI have no equivalent, so run the file directly.
- **Let native-task availability nudge language choice**: ADO has native file-path tasks for Bash/PowerShell/Python/Azure CLI. If the work lives in ADO, that gently favors those languages over Node/Go. It is a tiebreak, not a veto. Pick the right tool first.
- **Why**: shellcheck lints files, not YAML-embedded blocks. A real file runs locally with the same flags. YAML block-scalar indentation subtly breaks heredocs, backticks, and `$` expansion. If you add a second `if` or a loop inline, stop and extract the block.

## Python: pull missing packages with uv

When running Python needs an uninstalled package, use `uv` (cached ephemeral env), not `pip install` into system/global.

- **Library**: `uv run --with <package> python -c "..."` or `uv run --with <package> script.py` (repeat `--with` per package).
- **CLI tool**: `uvx <tool>` (for example `uvx ruff check`).
- If `uv` is not on `PATH`, fall back to `pip`/venv.

## Local clone layout

Clone under `~/Developer/` in a path that mirrors the remote URL, so host/owner/repo are visible from `cd`. Run `mkdir -p` on the parent directories first. Both `gh repo clone <owner>/<repo>` and `git clone` take the destination as the second arg.

- **`<host>/<owner>/<repo>` remotes**: `~/Developer/<host>/<owner>/<repo>` (for example `~/Developer/github.com/pszypowicz/dotfiles`).
- **Azure DevOps** (`dev.azure.com/<org>/<project>/_git/<repo>`): `~/Developer/dev.azure.com/<org>/<project>/<repo>`. Drop `_git` and keep org and project.
- **Scratch** (no remote): `~/Developer/_scratch/<name>`.
- **Forks** go under my owner (`github.com/pszypowicz/<repo>`) and upstream under its owner. Both can coexist for compare/cherry-pick.

## Git identity

Commits carry my GitHub no-reply address, never a personal or employer mailbox. Git config decides this, so no commit needs an explicit identity.

- **The default in every repo**: `pszypowicz@users.noreply.github.com`, set once in `~/.config/git/config`. It applies to public clones, forks, and scratch repos alike, so a new clone needs no identity step.
- **The only override**: a work overlay swaps in an employer identity for its Azure DevOps paths. Nothing else overrides the default. A `user.email` in a repo's own `.git/config` is a misconfiguration. Report it, but do not add one.
- **Never work around a missing identity** with `-c user.email=...`, `--author`, `GIT_AUTHOR_EMAIL`, or a `Co-authored-by` trailer. If git ever says `no email was given and auto-detection is disabled`, the config is broken. Stop and ask. A hostname-derived address leaks the machine, and an assistant account address is not mine.
- **Both no-reply forms are mine**: the bare `pszypowicz@users.noreply.github.com` and the older `2733699+pszypowicz@users.noreply.github.com`. GitHub accepts both for this account. Older commits carry the numeric form. Leave them, and never rewrite history to unify the two.
- **Merges created in the GitHub web UI** are committed by `GitHub <noreply@github.com>` and authored by the bare form. That is normal and needs no correction.

## Private overlay

Machine-specific rules live in a single private file stowed from whichever `dotfiles-private-*` overlay is active for this host.

@~/.config/claude/CLAUDE.private.md
