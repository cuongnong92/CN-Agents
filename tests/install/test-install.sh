#!/usr/bin/env bash
# Verifies install.sh links every skill into ~/.claude/skills and ~/.agents/skills, and into
# ~/.omp/agent/skills only when ~/.omp exists.
# Runs install.sh only against throwaway HOME directories.
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$test_dir/../.." && pwd)"
installer="$repo/install.sh"
skill="ask-chatgpt"
src="$repo/skills/$skill"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

[ -d "$src" ] || fail "missing skill fixture $src"

# 1. Fresh HOME: every skill is a symlink to the repo in both roots.
home1="$workdir/home1"
mkdir -p "$home1/.omp"
HOME="$home1" bash "$installer" >/dev/null || fail "install.sh failed on a fresh HOME"

for dir in "$repo"/skills/*/; do
  name="$(basename "$dir")"
  for root in .claude/skills .agents/skills .omp/agent/skills; do
    link="$home1/$root/$name"
    [ -L "$link" ] || fail "$link is not a symlink"
    [ "$(readlink "$link")" = "${dir%/}" ] || fail "$link does not point to ${dir%/}"
  done
done

# 2. Re-run: existing symlinks are reported as updated in both roots.
out2="$(HOME="$home1" bash "$installer")"
for root in "~/.claude/skills" "~/.agents/skills" "~/.omp/agent/skills"; do
  printf '%s\n' "$out2" | grep -Fqx "updated  $root/$skill" \
    || fail "re-run did not report 'updated  $root/$skill'"
done

# 3. Conflict: a real directory in ~/.agents/skills is reported, left untouched,
#    and does not stop install.sh from linking the other skills.
home2="$workdir/home2"
mkdir -p "$home2/.agents/skills/$skill"
echo keep > "$home2/.agents/skills/$skill/marker.txt"

if ! out3="$(HOME="$home2" bash "$installer" 2>&1)"; then
  fail "install.sh exited non-zero on a conflict"
fi

printf '%s\n' "$out3" | grep -Fq "conflict ~/.agents/skills/$skill" \
  || fail "conflict not reported for ~/.agents/skills/$skill"

conflict_path="$home2/.agents/skills/$skill"
[ -d "$conflict_path" ] && [ ! -L "$conflict_path" ] \
  || fail "conflicting real directory was replaced"
[ "$(cat "$conflict_path/marker.txt")" = "keep" ] \
  || fail "conflicting real directory contents changed"

for dir in "$repo"/skills/*/; do
  name="$(basename "$dir")"
  [ "$name" = "$skill" ] && continue
  [ -L "$home2/.agents/skills/$name" ] || fail "$name was not linked into ~/.agents/skills after a conflict"
done
[ -L "$home2/.claude/skills/$skill" ] || fail "$skill was not linked into ~/.claude/skills after a conflict"

[ ! -e "$home2/.omp" ] || fail "~/.omp was created on a machine without OMP"

echo "PASS"
