#!/usr/bin/env bash
# Local cleanup down to the default branch. Deletes only what is safe or approved.
# Usage: bash cleanup.sh <approved-file> [--no-tag-fetch]   (run from the main worktree)
# Approved lines (written by backup.sh, or added for items the user chose to discard):
#   branch <name> | worktree <path> | worktree-force <path> | tag <name> | stash <stash@{n}> | main-reset
# Without approval, a branch is deleted only if it is in main or fully on its remote branch,
# and a tag only if the remote has the same one. Prints a compact report.
set -uo pipefail
approved="${1:?approved file}"; [ -f "$approved" ] || : > "$approved"
has() { grep -qxF "$1" "$approved"; }
git fetch origin --prune --no-tags --quiet || { echo "ERROR cannot reach origin"; exit 1; }
default="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"; default="${default:-origin/main}"
main="${default#origin/}"; main_tree="$(git rev-parse "$default^{tree}")"
in_main() {
  git merge-base --is-ancestor "$1" "$default" 2>/dev/null && return 0
  [ "$(git merge-tree --write-tree "$default" "$1" 2>/dev/null | head -n1)" = "$main_tree" ]
}
kept=(); nb=0; nw=0; nt=0; ns=0
top="$(git rev-parse --show-toplevel)"

# 1. Worktrees other than the main one.
git worktree list --porcelain | awk '/^worktree /{print substr($0,10)}' | tail -n +2 | while read -r p; do
  if has "worktree-force $p"; then git worktree unlock "$p" 2>/dev/null; git worktree remove --force --force "$p"
  elif [ -d "$p" ]; then git worktree remove "$p" 2>/dev/null || echo "KEPT worktree $p (has changes; not approved)"
  fi
done
git worktree prune
nw=$(( $(git worktree list | wc -l) - 1 ))

# 2-3. Switch to main and update it.
git -C "$top" switch -q "$main" 2>/dev/null || { echo "ERROR cannot switch to $main (uncommitted files?)"; exit 1; }
if [ -n "$(git status --porcelain)" ]; then echo "ERROR main worktree has uncommitted files"; exit 1; fi
if [ "$(git rev-list --count "$default..$main")" -gt 0 ]; then
  if has main-reset; then git reset -q --keep "$default"; else kept+=("$main has local commits (not approved)"); fi
else git pull -q --ff-only --no-tags || kept+=("$main could not fast-forward"); fi

# 4. Branches.
for b in $(git for-each-ref --format='%(refname:short)' refs/heads); do
  [ "$b" = "$main" ] && continue
  up="$(git rev-parse -q --verify "refs/remotes/origin/$b" >/dev/null && echo "origin/$b")"
  if in_main "$b" || has "branch $b" || { [ -n "$up" ] && git merge-base --is-ancestor "$b" "$up"; }; then
    git branch -qD "$b" && nb=$((nb+1))
  else kept+=("branch $b (not in main, not saved)"); fi
done

# 5. Tags.
remote_tags="$(git ls-remote --tags origin 2>/dev/null)"
for t in $(git tag); do
  sha="$(git rev-parse "refs/tags/$t")"
  if has "tag $t" || printf '%s\n' "$remote_tags" | grep -qx "$sha	refs/tags/$t"; then git tag -d "$t" >/dev/null && nt=$((nt+1))
  else kept+=("tag $t (not on remote, not saved)"); fi
done

# 6. Stashes, highest index first so the numbers do not shift.
for s in $(git stash list --format='%gd' | sort -t'{' -k2 -rn); do
  if has "stash $s"; then git stash drop -q "$s" && ns=$((ns+1)); else kept+=("$s (not saved)"); fi
done

# 7-8. Optional tag fetch off, then tidy.
[ "${2:-}" = --no-tag-fetch ] && git config remote.origin.tagOpt --no-tags
git remote prune origin >/dev/null; git gc --quiet

# 9. Report.
echo "DELETED branches=$nb tags=$nt stashes=$ns"
echo "WORKTREES_LEFT $nw"
echo "MAIN $(git rev-parse --short HEAD) origin=$(git rev-parse --short "$default")"
echo "BRANCHES $(git branch --format='%(refname:short)' | tr '\n' ' ')"
echo "STATUS $( [ -z "$(git status --porcelain)" ] && echo clean || echo dirty)"
for k in "${kept[@]}"; do echo "KEPT $k"; done
echo "## END"
