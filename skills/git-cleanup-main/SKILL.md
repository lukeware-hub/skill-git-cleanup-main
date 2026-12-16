---
name: git-cleanup-main
description: Clean the local git repository down to an up-to-date main, saving all other work as remote branches first. Run only via /git-cleanup-main.
disable-model-invocation: true
---

# Git cleanup: only `main` locally, everything else saved on the remote

Token budget: no subagents; the scripts do the git work; read only their output. Target: 3 tool calls (inventory, one `AskUserQuestion`, one execute); every extra call re-reads the whole context.
`S` = this skill's `scripts` folder. Run in Bash (Git Bash on Windows) from the repository root. Talk in the session's language.

**Hard rules:** never delete a remote branch or tag; never `push --force`, `reset --hard` or `clean -fdx`; delete locally only what is in main, confirmed on the remote, or discarded by name with approval; if a backup fails, keep the item and report it.

## 1. Inventory
`bash S/inventory.sh . && gh repo view --json viewerPermission 2>/dev/null` in ONE Bash call (the second part is the push-access check) — on `ERROR`, stop and report. If `DEFAULT` is not `main`, use it wherever this says main.
States: branch `IN_MAIN` / `ON_REMOTE` and tag `SAME_ON_REMOTE` are cleaned without asking. Everything else needs a decision: branch `ONLY_LOCAL`, `AHEAD_OF_REMOTE`, `MAIN_HAS_LOCAL_COMMITS`; worktree `uncommitted-files>0`, `head NOT_IN_MAIN`, `ignored-to-review`, `LOCKED`/`HAS_SUBMODULES`; any stash; tag `LOCAL_ONLY`/`DIFFERENT_ON_REMOTE`. `rebuildable-ignored` folders go with their worktree.
If nothing needs a decision, ask only the tag-fetch question of step 3, then run step 3.

## 2. Decide and back up
Push access comes from step 1 (no output: trust the push result).
Ask everything in ONE `AskUserQuestion` call (one question per item, max 4), first option recommended, including the step 3 tag-fetch question. More than 4 decisions: group items of the same kind into one multi-select question ("Save to remote and clean" for each listed item, default all); never a second call. No room left: use the recommended tag-fetch answer and say so in the summary:
- **Save to remote and clean (Recommended)** as `backup/<name>-<YYYYMMDD>` (an `AHEAD_OF_REMOTE` branch of the user's own: its own remote branch).
- **Discard** — say what is lost.
- **Keep locally**.
For `ignored-to-review` files (maybe secrets): ask "delete with the worktree" or "keep the worktree"; never commit them. A `DIFFERENT_ON_REMOTE` tag is saved under a new name.

Then run steps 2 and 3 in ONE Bash call: write the plan file in the scratchpad with a heredoc (format in the header of `S/backup.sh`), run `bash S/backup.sh <plan> <approved>`, then `bash S/cleanup.sh <approved> [--no-tag-fetch]`. Append discards to `<approved>` (`branch X`, `worktree-force PATH`, `tag T`, `stash stash@{n}`, `main-reset`). A `LOCKED` worktree the user approved uses `worktree-force`.
Only if two or more backups exist, add to the same `AskUserQuestion` call an offer to merge them into one branch `backup/uniao-<YYYYMMDD>` in a temp worktree from `origin/main`; default is No.

## 3. Clean
Tag fetching is asked in step 2 (Recommended: stop fetching tags). `S/cleanup.sh` runs in the same Bash call as the backup. It deletes only safe or approved items and prints `KEPT` lines for the rest.

## 4. Summary
Short, from the script output: final state (main = origin/main sha, or what was kept and why), saved on remote (`old -> new`, GitHub link `https://github.com/<owner>/<repo>/tree/<name>`), counts deleted, discarded, pending. End: "Deleted local commits stay in the reflog for about 90 days."
