#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT
export GIT_CONFIG_GLOBAL="$TEMP/gitconfig"
export GIT_CONFIG_NOSYSTEM=1
export HOME="$TEMP/home"
mkdir -p "$HOME"
mkdir -p "$TEMP/repo"
cd "$TEMP/repo"
git init -q -b main
git config user.email tests@example.com
git config user.name Tests
printf 'hello\n' > tracked.txt
git add .; git commit -qm initial
# Git config wizard: whitespace-only input selects built-ins.
printf '  \n\t\n\n\n\n\n\n\n\n\n' | "$ROOT/wt" config > "$TEMP/wizard.txt"
[[ "$(git config --global wt.root)" == '~/.worktrees' ]]
[[ "$(git config --global wt.strategy)" == global ]]
[[ "$(git config --global wt.separator)" == / ]]
"$ROOT/wt" create feature-one > "$TEMP/path"
path=$(cat "$TEMP/path")
[[ -d "$path" && "$path" == "$HOME/.worktrees/repo/feature-one" ]]
[[ "$(git -C "$path" branch --show-current)" == feature-one ]]
[[ "$("$ROOT/wt" cd feature-one)" == "$path" ]]
[[ "$("$ROOT/wt" co feature-one)" == "$path" ]]
status=$("$ROOT/wt" status)
expected=$(printf '* main (clean)\n      branch: main\n      upstream: (none)\n      path: %s\n  feature-one (clean)\n      branch: feature-one\n      upstream: (none)\n      path: %s\n' "$TEMP/repo" "$path")
[[ "$status" == "$expected" ]]
listing=$("$ROOT/wt" ls)
expected=$(printf '* main\n      main: %s\n  feature-one\n      feature-one: %s\n' "$TEMP/repo" "$path")
[[ "$listing" == "$expected" ]]
# Verify upstream counts, dirty state and the current marker on the name line.
git branch --set-upstream-to=main feature-one >/dev/null
status=$(cd "$path"; "$ROOT/wt" status)
expected=$(printf '  main (clean)\n      branch: main\n      upstream: (none)\n      path: %s\n* feature-one (clean)\n      branch: feature-one\n      upstream: behind: 0, ahead: 0\n      path: %s\n' "$TEMP/repo" "$path")
[[ "$status" == "$expected" ]]
git -C "$path" commit --allow-empty -qm feature-ahead
git commit --allow-empty -qm main-ahead
printf 'dirty\n' > "$path/status-untracked"
status=$(cd "$path"; "$ROOT/wt" status)
expected=$(printf '  main (clean)\n      branch: main\n      upstream: (none)\n      path: %s\n* feature-one (dirty)\n      branch: feature-one\n      upstream: behind: 1, ahead: 1\n      path: %s\n' "$TEMP/repo" "$path")
[[ "$status" == "$expected" ]]
rm "$path/status-untracked"
"$ROOT/wt" rm feature-one
[[ ! -e "$path" ]]
# User-configured strategies, branch separators, and paths with spaces.
git config --global wt.strategy sibling-repo
git config --global wt.separator -
"$ROOT/wt" create feat/with-slash > "$TEMP/path"
path=$(cat "$TEMP/path")
[[ -d "$path" && "$path" == "$TEMP/repo-feat-with-slash" ]]
# Existing branch is checked out into a new worktree.
"$ROOT/wt" rm feat/with-slash
[[ -z "$(git worktree list --porcelain | grep feat-with-slash || :)" ]]
"$ROOT/wt" co feat/with-slash >/dev/null
# Dirty worktrees cannot be deleted without explicit cleanup.
printf 'dirty\n' > "$path/untracked.txt"
if "$ROOT/wt" rm feat/with-slash >/dev/null 2>&1; then echo 'ERROR: removed dirty worktree' >&2; exit 1; fi
rm "$path/untracked.txt"
"$ROOT/wt" rm feat/with-slash
# Remove by actual worktree directory name, not only the branch name.
git config --global wt.strategy global
git config --global wt.root "$TEMP/named-worktrees"
"$ROOT/wt" create fix/do-thing > "$TEMP/path"
path=$(cat "$TEMP/path")
[[ "${path##*/}" == fix-do-thing ]]
"$ROOT/wt" rm fix-do-thing
[[ ! -e "$path" ]]
"$ROOT/wt" co fix/do-thing > "$TEMP/path"
path=$(cat "$TEMP/path")
"$ROOT/wt" rm fix/do-thing
[[ ! -e "$path" ]]
# If a branch name is also another worktree's directory name,
# refuse to guess which worktree the user intended to remove.
"$ROOT/wt" co fix/do-thing > "$TEMP/path"
path=$(cat "$TEMP/path")
# Navigation accepts branch names, folder names, and full paths.
[[ "$("$ROOT/wt" cd fix/do-thing)" == "$path" ]]
[[ "$("$ROOT/wt" cd fix-do-thing)" == "$path" ]]
[[ "$("$ROOT/wt" sw fix-do-thing)" == "$path" ]]
[[ "$("$ROOT/wt" switch fix-do-thing)" == "$path" ]]
[[ "$("$ROOT/wt" cd "$path")" == "$path" ]]
# Unknown copy target must not silently fall back to the current checkout.
if "$ROOT/wt" copy not-an-existing-worktree > /dev/null 2>&1; then
  echo 'ERROR: wt copy accepted a missing target' >&2; exit 1
fi
git worktree add -q -b fix-do-thing "$TEMP/other-branch" main
if "$ROOT/wt" rm fix-do-thing > "$TEMP/ambiguous.stdout" 2> "$TEMP/ambiguous.stderr"; then
  echo 'ERROR: ambiguous worktree name was accepted' >&2; exit 1
fi
grep -q 'ambiguous worktree' "$TEMP/ambiguous.stderr"
if "$ROOT/wt" cd fix-do-thing > /dev/null 2>&1; then
  echo 'ERROR: ambiguous cd target selected' >&2; exit 1
fi
if "$ROOT/wt" copy fix-do-thing > /dev/null 2>&1; then
  echo 'ERROR: ambiguous copy target selected' >&2; exit 1
fi
[[ -d "$path" && -d "$TEMP/other-branch" ]]
"$ROOT/wt" rm "$path"
"$ROOT/wt" rm fix-do-thing
[[ ! -e "$path" && ! -e "$TEMP/other-branch" ]]
# Preserve spaces in worktree root.
git config --global wt.strategy global
git config --global wt.root "$TEMP/root with spaces"
"$ROOT/wt" create with-spaces > "$TEMP/path"
[[ -d "$(cat "$TEMP/path")" ]]
# Config scope override.
"$ROOT/wt" config set strategy parent-dotdir --global
[[ "$(git config --global wt.strategy)" == parent-dotdir ]]
"$ROOT/wt" config --local set strategy parent-branches
[[ "$(git config --local wt.strategy)" == parent-branches ]]
# File copying from main checkout.
printf '.env\n' >> .gitignore
git add .gitignore; git commit -qm ignore-env
printf 'TOKEN=x\n' > .env
git config --local --add wt.copy .env
"$ROOT/wt" create copy-env > "$TEMP/path"
[[ "$(cat "$(cat "$TEMP/path")/.env")" == 'TOKEN=x' ]]
copy_path=$(cat "$TEMP/path")
rm "$copy_path/.env"
"$ROOT/wt" copy copy-env
[[ "$(cat "$copy_path/.env")" == 'TOKEN=x' ]]
rm "$copy_path/.env"
"$ROOT/wt" copy "$copy_path"
[[ "$(cat "$copy_path/.env")" == 'TOKEN=x' ]]
# Detached creation defaults to the calling worktree's HEAD, not main.
git -C "$copy_path" commit --allow-empty -qm feature-only
feature_head=$(git -C "$copy_path" rev-parse HEAD)
main_head=$(git rev-parse HEAD)
[[ "$feature_head" != "$main_head" ]]
before_refs=$(git for-each-ref --format='%(refname) %(objectname)' refs/heads)
detached_path=$(cd "$copy_path"; "$ROOT/wt" create --detach inspect)
[[ "$detached_path" == "$TEMP/inspect" && -d "$detached_path" ]]
[[ "$(git -C "$detached_path" rev-parse HEAD)" == "$feature_head" ]]
! git -C "$detached_path" symbolic-ref --quiet HEAD
[[ "$(cat "$detached_path/.env")" == 'TOKEN=x' ]]
[[ "$("$ROOT/wt" cd inspect)" == "$detached_path" ]]
git tag snapshot-test "$main_head"
tag_path=$("$ROOT/wt" --no-copy create --detach inspect-tag snapshot-test)
[[ "$(git -C "$tag_path" rev-parse HEAD)" == "$main_head" && ! -e "$tag_path/.env" ]]
! git -C "$tag_path" symbolic-ref --quiet HEAD
sha_path=$("$ROOT/wt" --no-copy create --detach inspect-sha "$feature_head")
[[ "$(git -C "$sha_path" rev-parse HEAD)" == "$feature_head" ]]
! git -C "$sha_path" symbolic-ref --quiet HEAD
# A name matching a branch is still just a name, provided its path is free.
same_path=$("$ROOT/wt" --no-copy create --detach main main)
[[ "$(git -C "$same_path" rev-parse HEAD)" == "$main_head" ]]
! git -C "$same_path" symbolic-ref --quiet HEAD
[[ "$(git for-each-ref --format='%(refname) %(objectname)' refs/heads)" == "$before_refs" ]]
listing=$("$ROOT/wt" ls)
[[ "$listing" == *'(detached)'*"$detached_path"* ]]
listing=$("$ROOT/wt" status)
[[ "$listing" == *$'  inspect (clean)\n      branch: (detached)\n      upstream: (none)\n      path: '"$detached_path"$'\n'* || "$listing" == *$'  inspect (clean)\n      branch: (detached)\n      upstream: (none)\n      path: '"$detached_path" ]]
for invalid in '' --bad ../escape; do
  if "$ROOT/wt" create --detach "$invalid" >/dev/null 2>&1; then exit 1; fi
done
if "$ROOT/wt" create --detach >/dev/null 2>&1; then exit 1; fi
if "$ROOT/wt" create --detach inspect-tag >/dev/null 2>&1; then exit 1; fi
if "$ROOT/wt" create --detach invalid-base no-such-ref >/dev/null 2>&1; then exit 1; fi
[[ ! -e "$TEMP/invalid-base" ]]
if "$ROOT/wt" create --detach too-many HEAD extra >/dev/null 2>&1; then exit 1; fi
rm "$detached_path/.env"
"$ROOT/wt" rm inspect
"$ROOT/wt" rm inspect-tag
"$ROOT/wt" rm "$sha_path"
"$ROOT/wt" rm "$same_path"
[[ ! -e "$detached_path" && ! -e "$tag_path" && ! -e "$sha_path" && ! -e "$same_path" ]]
[[ "$(git for-each-ref --format='%(refname) %(objectname)' refs/heads)" == "$before_refs" ]]
# Permanent names survive switching branches and detaching HEAD.
named=$("$ROOT/wt" --no-copy create --name workspace1 named-first)
[[ "$named" == "$TEMP/workspace1" ]]
git -C "$named" switch -q -c named-second
[[ "$("$ROOT/wt" cd workspace1)" == "$named" ]]
[[ "$("$ROOT/wt" cd named-second)" == "$named" ]]
listing=$("$ROOT/wt" ls)
[[ "$listing" == *$'  workspace1\n      named-second: '"$named"$'\n'* || "$listing" == *$'  workspace1\n      named-second: '"$named" ]]
# The current marker is on the name line, even when invoked from the named worktree.
current_listing=$(cd "$named"; "$ROOT/wt" ls)
[[ "$current_listing" == *$'* workspace1\n      named-second: '"$named"$'\n'* || "$current_listing" == *$'* workspace1\n      named-second: '"$named" ]]
[[ "$("$ROOT/wt" list)" == "$listing" ]]
named_status=$(cd "$named"; "$ROOT/wt" status)
[[ "$named_status" == *$'* workspace1 (clean)\n      branch: named-second\n      upstream: (none)\n      path: '"$named"$'\n'* || "$named_status" == *$'* workspace1 (clean)\n      branch: named-second\n      upstream: (none)\n      path: '"$named" ]]
git -C "$named" switch -q --detach
listing=$("$ROOT/wt" ls)
[[ "$listing" == *$'  workspace1\n      (detached): '"$named"$'\n'* || "$listing" == *$'  workspace1\n      (detached): '"$named" ]]
git -C "$named" switch -q named-second
[[ "$("$ROOT/wt" rename workspace1 named-third)" == "$named" ]]
[[ "$("$ROOT/wt" cd workspace1)" == "$named" ]]
"$ROOT/wt" copy --name permanent-review workspace1
[[ "$("$ROOT/wt" cd permanent-review)" == "$named" ]]
"$ROOT/wt" name workspace1 permanent-review
if "$ROOT/wt" create --name workspace1 duplicate-name >/dev/null 2>&1; then exit 1; fi
! git show-ref --verify --quiet refs/heads/duplicate-name
review=$("$ROOT/wt" --no-copy create --detach --name review HEAD)
[[ "$("$ROOT/wt" cd review)" == "$review" ]]
! git -C "$review" symbolic-ref --quiet HEAD
git config --local wt.strategy sibling-repo
"$ROOT/wt" migrate > /dev/null
[[ "$("$ROOT/wt" cd workspace1)" == "$TEMP/repo-workspace1" ]]
[[ "$("$ROOT/wt" cd review)" == "$TEMP/repo-review" ]]
"$ROOT/wt" rm review
"$ROOT/wt" rm workspace1
[[ ! -e "$TEMP/repo-workspace1" && ! -e "$TEMP/repo-review" ]]
git show-ref --verify --quiet refs/heads/named-third
clone=$("$ROOT/wt" clone --name primary "$TEMP/repo" "$TEMP/named-clone")
[[ "$(cd "$clone"; "$ROOT/wt" cd primary)" == "$clone" ]]
echo 'tests passed'
