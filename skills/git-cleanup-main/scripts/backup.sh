#!/usr/bin/env bash
# Saves approved items as remote branches/tags and confirms each with ls-remote.
# Usage: bash backup.sh <plan-file> <approved-file>   (run from the repository root)
# Plan lines (one per item):
#   branch <local-branch> <remote-name>   (use the default branch name for local commits on main)
#   head <worktree-path> <remote-name>     (detached head with commits not in main)
#   worktree <worktree-path> <remote-name> (uncommitted files; committed on a NEW branch)
#   stash <stash@{n}> <remote-name>
#   tag <tag> [<new-remote-name>]
# Every confirmed item is appended to <approved-file>, which cleanup.sh reads.
# Prints one line per item: OK or FAIL. Never force-pushes, never deletes.
set -uo pipefail
plan="${1:?plan file}"; approved="${2:?approved file}"
main="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"; main="${main#origin/}"; main="${main:-main}"

confirm() { # <local-sha> <remote-ref>
  [ "$(git ls-remote origin "$2" | awk '{print $1}' | head -n1)" = "$1" ]
}
push_ref() { # <sha> <remote-ref>
  git push -q origin "$1:$2" 2>/dev/null && confirm "$(git rev-parse "$1")" "$2"
}
ok() { echo "OK $*"; }
fail() { echo "FAIL $*"; }

while read -r kind src name || [ -n "$kind" ]; do
  case "$kind" in ''|'#'*) continue;; esac
  case "$kind" in
    branch)
      if push_ref "refs/heads/$src" "refs/heads/$name"; then
        ok "branch $src -> $name"
        [ "$src" = "$main" ] && echo "main-reset" >> "$approved" || echo "branch $src" >> "$approved"
      else fail "branch $src -> $name"; fi ;;
    head)
      sha="$(git -C "$src" rev-parse HEAD)"
      if push_ref "$sha" "refs/heads/$name"; then ok "head $src -> $name"; echo "worktree $src" >> "$approved"
      else fail "head $src -> $name"; fi ;;
    worktree)
      if git -C "$src" switch -q -c "$name" && git -C "$src" add -A 2>/dev/null &&
         git -C "$src" commit -qm "Backup of uncommitted work" && push_ref "$(git -C "$src" rev-parse HEAD)" "refs/heads/$name"; then
        ok "worktree $src -> $name"; printf 'worktree %s\nbranch %s\n' "$src" "$name" >> "$approved"
      else fail "worktree $src -> $name"; fi ;;
    stash)
      tmp="$(mktemp -d)/stash-backup"
      if git worktree add -q --detach "$tmp" "$src^1" && (cd "$tmp" && git stash apply -q --index "$src" && git add -A 2>/dev/null &&
           git commit -qm "Backup of stash $src") && push_ref "$(git -C "$tmp" rev-parse HEAD)" "refs/heads/$name"; then
        ok "stash $src -> $name"; echo "stash $src" >> "$approved"
      else fail "stash $src -> $name"; fi
      git worktree remove --force "$tmp" 2>/dev/null ;;
    tag)
      dest="refs/tags/${name:-$src}"
      if git push -q origin "refs/tags/$src:$dest" 2>/dev/null &&
         [ -n "$(git ls-remote origin "$dest")" ]; then ok "tag $src -> ${name:-$src}"; echo "tag $src" >> "$approved"
      else fail "tag $src -> ${name:-$src}"; fi ;;
    *) fail "unknown kind: $kind" ;;
  esac
done < "$plan"
