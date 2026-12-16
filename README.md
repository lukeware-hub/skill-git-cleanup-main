# skill-git-cleanup-main

English | [Português](README.pt-BR.md)

A Claude Code plugin with one skill, `git-cleanup-main`: it cleans your **local** git repository down to one
up-to-date `main` branch, without losing any work.

Everything that is not in `main` (branches, worktrees, uncommitted files, stashes, tags) is first **saved as a branch
on the remote**, with your approval, and only then removed locally. Remote branches are never deleted.

## Contents

- [How it works](#how-it-works)
- [What you get at the end](#what-you-get-at-the-end)
- [Requirements](#requirements)
- [Install](#install)
- [Use it](#use-it)
- [Rules the skill follows](#rules-the-skill-follows)
- [Update and uninstall](#update-and-uninstall)
- [Renamed from git-cleanup-main](#renamed-from-git-cleanup-main)
- [Limits](#limits)
- [Privacy and safety](#privacy-and-safety)
- [Develop and test](#develop-and-test)
- [License](#license)

## How it works

1. **Inventory (read-only).** `scripts/inventory.sh` fetches `origin`, finds the default branch and classifies every
   branch, worktree, stash and tag as already in `main`, already on the remote, or needing a decision. You see a
   short table before anything changes.
2. **One decision per item.** Save to the remote and clean (recommended), discard, or keep. You choose each backup
   name (a name is suggested). Every push is confirmed with `git ls-remote` before the local copy is removed.
3. **Optional join.** Two or more saved items can be merged into one remote branch, in a temporary worktree that is
   removed afterwards.
4. **Local cleanup.** It removes the other worktrees, switches to `main`, updates it from `origin/main` (fast-forward,
   or `git reset --keep` after its local commits were saved), deletes local branches, local tags and stashes, and
   runs `git gc`. It also offers to stop fetching tags in that repository, so they do not come back on the next
   `git fetch`.
5. **Summary.** What was saved and where, what was joined, what was deleted, what was discarded with your approval,
   and anything still pending.

Every question is multiple choice. The first option is the recommended one, with its reason in plain words.

How each kind of work is saved:

| Work | Saved as |
| --- | --- |
| Local branch, or local commits on `main` | The branch pushed under the backup name |
| Branch already pushed with the same commits | Nothing new: its remote branch is the backup |
| Branch with commits its remote branch lacks | Pushed to its own remote branch, or under a new backup name |
| Detached worktree with commits | That commit pushed under the backup name |
| Worktree with uncommitted or new files | A new backup branch with one commit holding those files; your branch is not changed |
| Stash | Rebuilt as a normal commit (including its new files) and pushed under the backup name |
| Local tag | Pushed to the remote (a tag that differs from the remote one goes under a new name) |

It recognizes work that reached `main` through a squash merge or a cherry-pick, so those branches are deleted without
questions.

## What you get at the end

- Local repository: only `main`, equal to `origin/main`. No other local branches, no local tags, no extra worktrees,
  no stashes.
- Every piece of work that was not in `main` lives in a remote branch (by default `backup/<branch>-<YYYYMMDD>`; you
  choose the name).
- Optionally, all those pieces joined into one remote branch (for example `backup/uniao-20261201`), with conflicts
  solved and explained.
- A short summary in plain words, like this one:

```
Final state
  Local repository has only `main`, equal to origin/main (6b0bccb).

Saved on the remote
  feat-x            -> backup/feat-x-20261201
  worktree wt-dirty -> backup/wip-20261201 (2 uncommitted files)
  feature-pushed    -> already on origin/feature-pushed (no copy needed)

Joined branch
  backup/uniao-20261201 = feat-x + feat-y, 1 conflict in app.txt solved, tests: not run

Deleted locally
  6 branches, 3 worktrees, 2 tags, 1 stash

Pending
  nothing

Safety net: deleted local commits stay in the local reflog for about 90 days.
```

## Requirements

| Need | Why |
| --- | --- |
| [Claude Code](https://docs.claude.com/en/docs/claude-code) | runs the skill |
| Git 2.38 or newer (`git --version`) | the skill uses `git merge-tree --write-tree` to detect squash merges |
| Bash (Git Bash on Windows, any shell on macOS and Linux) | runs `scripts/inventory.sh` |
| A remote named `origin` where you can push | backups are pushed there |
| GitHub CLI `gh` (optional) | checks your push permission on GitHub repositories |

## Install

**Option A: inside Claude Code** (type these in the chat box):

```
/plugin marketplace add lukeware-hub/skill-git-cleanup-main
/plugin install skill-git-cleanup-main@skill-git-cleanup-main
```

**Option B: from a terminal:**

```
claude plugin marketplace add lukeware-hub/skill-git-cleanup-main
claude plugin install skill-git-cleanup-main@skill-git-cleanup-main
```

**Option C: ask Claude.** Say: "install the skill-git-cleanup-main plugin from the lukeware-hub/skill-git-cleanup-main
marketplace". Claude runs the commands of option B.

Then **start a new Claude Code session** (or restart the app) so the skill is loaded. Check it with
`claude plugin list`: you should see `skill-git-cleanup-main@skill-git-cleanup-main`, status enabled.

If you had an older manual copy of the skill in `~/.claude/skills/git-cleanup-main`, remove that folder so the skill
is not loaded twice. It may hold older rules.

## Use it

Inside a repository, ask in your own words, or type the command. The command is
`/skill-git-cleanup-main:git-cleanup-main`.

| you ask | what you get |
| --- | --- |
| "limpa o repositório, deixa só a main" | the inventory, one decision per item, then a repository with only `main` |
| "clean up my local branches and worktrees" | the same flow |
| "delete merged branches and sync main" | merged branches deleted, `main` updated from `origin/main` |

The skill speaks the language of your session.

## Rules the skill follows

1. Cleaning means cleaning the whole local environment (branches, tags, worktrees, stashes) and leaving only an
   up-to-date `main`.
2. Before deleting anything, it checks every branch, worktree, stash and tag. For each one with work that is not in
   `main`, it asks whether to save it to a remote backup branch and clean it, discard it, or keep it.
3. When two or more saved items carry code, it tells you ("I noticed there are changes in branch X and branch Y that
   are not in main") and asks whether to join them into one remote branch. If yes, it merges them, solves the
   conflicts (asking when the right answer is not clear), and asks before running any tests.
4. When everything is safe, it deletes all local branches and keeps on the remote only what you asked to keep. Remote
   branches and remote tags are never deleted.
5. End state: local git clean with only `main`; every backup and the joined branch live on the remote, not locally.
6. At the end it shows a plain, short summary of what it did.

## Update and uninstall

Update (then start a new session):

```
claude plugin marketplace update skill-git-cleanup-main
claude plugin update skill-git-cleanup-main@skill-git-cleanup-main
```

Uninstall:

```
claude plugin uninstall skill-git-cleanup-main@skill-git-cleanup-main
claude plugin marketplace remove skill-git-cleanup-main
```

## Renamed from git-cleanup-main

Until 1.0.1 this plugin was `git-cleanup-main`. If you installed it under that name, remove the old install, then
install it again with the commands above:

```
claude plugin uninstall git-cleanup-main@git-cleanup-main
claude plugin marketplace remove git-cleanup-main
```

The skill itself is the same; only the plugin name changed, so it now shows as
`skill-git-cleanup-main:git-cleanup-main`.

## Limits

- It works on the repository in the current folder, and only on the local side. It never deletes remote branches or
  remote tags.
- Without push access to `origin`, nothing that needs a backup is deleted.
- If the default branch is not `main`, the skill says so and uses that branch instead.
- If anything cannot be saved (push failed), it stays locally and is reported; the end state is then not "only main".

See the [release notes](https://github.com/lukeware-hub/skill-git-cleanup-main/releases) for what each version
changed.

## Privacy and safety

- No `git push --force`, no `git reset --hard`, no `git clean -fdx`.
- A local item is deleted only after its work is in `main`, or its backup is confirmed on the remote with
  `git ls-remote`, or you approved discarding it by name.
- Ignored files such as `.env` are never pushed. The skill lists them and asks before they are deleted with their
  worktree.
- Nothing is sent anywhere except the backup branches you approve, pushed to your own `origin`.

## Develop and test

`tests/make-sandbox.sh` builds a throwaway repository with every case above (squash merge, stash with new files, dirty
worktree with `.env`, conflicting branches, `main` ahead of the remote, local tags):

```bash
bash tests/make-sandbox.sh /tmp/git-cleanup-sandbox
bash skills/git-cleanup-main/scripts/inventory.sh /tmp/git-cleanup-sandbox/work
claude plugin validate .
```

Then open Claude Code in `/tmp/git-cleanup-sandbox/work` and run `/git-cleanup-main`.

## License

[MIT](LICENSE)
