---
name: git-cleanup-main
description: Clean the local git repository down to an up-to-date main, saving all other work as remote branches first. Run only via /git-cleanup-main.
disable-model-invocation: true
---

# Git cleanup: only `main` locally, everything else saved on the remote

Token budget: no subagents; the scripts do the git work; read only their output; one `AskUserQuestion` call for all decisions.
`S` = this skill's `scripts` folder. Run in Bash (Git Bash on Windows) from the repository root. Talk in the session's language.

**Hard rules:** never delete a remote branch or tag; never `push --force`, `reset --hard` or `clean -fdx`; delete locally only what is in main, confirmed on the remote, or discarded by name with approval; if a backup fails, keep the item and report it.

## 1. Inventory
`bash S/inventory.sh .` — on `ERROR`, stop and report. If `DEFAULT` is not `main`, use it wherever this says main.
States: branch `IN_MAIN` / `ON_REMOTE` and tag `SAME_ON_REMOTE` are cleaned without asking. Everything else needs a decision: branch `ONLY_LOCAL`, `AHEAD_OF_REMOTE`, `MAIN_HAS_LOCAL_COMMITS`; worktree `uncommitted-files>0`, `head NOT_IN_MAIN`, `ignored-to-review`, `LOCKED`/`HAS_SUBMODULES`; any stash; tag `LOCAL_ONLY`/`DIFFERENT_ON_REMOTE`. `rebuildable-ignored` folders go with their worktree.
If nothing needs a decision, skip to step 3.

## 2. Decide and back up
Check push access once (`gh repo view --json viewerPermission`, else trust the push result).
Ask everything in ONE `AskUserQuestion` call (one question per item, max 4 per call), first option recommended:
- **Save to remote and clean (Recommended)** as `backup/<name>-<YYYYMMDD>` (an `AHEAD_OF_REMOTE` branch of the user's own: its own remote branch).
- **Discard** — say what is lost.
- **Keep locally**.
For `ignored-to-review` files (maybe secrets): ask "delete with the worktree" or "keep the worktree"; never commit them. A `DIFFERENT_ON_REMOTE` tag is saved under a new name.

Write the saves to a plan file in the scratchpad (format in the header of `S/backup.sh`) and run `bash S/backup.sh <plan> <approved>`. Append discards to `<approved>` (`branch X`, `worktree-force PATH`, `tag T`, `stash stash@{n}`, `main-reset`). A `LOCKED` worktree the user approved uses `worktree-force`.
Only if two or more backups exist, offer once to merge them into one branch `backup/uniao-<YYYYMMDD>` in a temp worktree from `origin/main`; default is No.

## 3. Clean
Ask once (Recommended: yes) whether to stop fetching tags. Then `bash S/cleanup.sh <approved> [--no-tag-fetch]`. It deletes only safe or approved items and prints `KEPT` lines for the rest.

## 4. Summary
Short, from the script output: final state (main = origin/main sha, or what was kept and why), saved on remote (`old -> new`, GitHub link `https://github.com/<owner>/<repo>/tree/<name>`), counts deleted, discarded, pending. End: "Deleted local commits stay in the reflog for about 90 days."
