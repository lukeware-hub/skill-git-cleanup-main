# Changelog

## 1.2.1 - 2026-12-16

**Changed**
- Fewer model round trips (each re-reads the full context): inventory and push check in one Bash call; all questions, tag fetch and backup merge included, in one `AskUserQuestion` call; backup and cleanup in one Bash call. Target: 3 tool calls instead of 6.

## 1.2.0 - 2026-12-16

**Changed**
- Token cost cut: the skill loads only via `/git-cleanup-main` (`disable-model-invocation: true`); it is never auto-loaded or listed in a session.
- New `backup.sh` (push + `ls-remote` confirmation) and `cleanup.sh` (safe local cleanup + compact report) do the git work in one call each.
- `SKILL.md` cut from ~11.7 KB to ~3 KB; all decisions asked in one `AskUserQuestion` call; the join step is offered only with 2+ backups.

## 1.1.0 - 2026-12-04

**Changed**
- Renamed to `skill-git-cleanup-main` (repo, marketplace and plugin). Install with `claude plugin install skill-git-cleanup-main@skill-git-cleanup-main`.
- README rewritten (EN and pt-BR).

## 1.0.1 - 2026-12-01

**Changed**
- Every question is multiple choice with clear options about the repository in use; the first option is always the recommended one, with its reason in plain words.
- Before asking, the skill reads the inventory, the repository state and the project's code or docs, and asks only if real doubt remains.

## 1.0.0 - 2026-12-01

First public version.

**New**
- Cleans the whole local repository down to an up-to-date `main`: local branches, local tags, worktrees and stashes.
- Every item with work not in `main` is saved as a remote branch after your approval, with a name you choose.
- Optional join of all saved work into one remote branch, with conflicts solved and explained.
- Read-only inventory script (`scripts/inventory.sh`) that also recognizes squash merges and cherry-picks.
- Plain final summary: saved, joined, deleted, discarded, pending.

**Safety**
- Remote branches and remote tags are never deleted.
- No force push, no `reset --hard`, no `git clean -fdx`.
- Each backup push is confirmed with `git ls-remote` before the local copy is deleted.
- Ignored files such as `.env` are never pushed; they are listed and deleted only with your approval.
- A stash is saved as a normal commit, so its new files are not lost.
