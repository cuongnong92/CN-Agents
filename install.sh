#!/usr/bin/env bash
# Link every skill in ./skills into ~/.claude/skills and ~/.agents/skills (repo stays the source of truth).
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for root in .claude/skills .agents/skills; do
  dest="${HOME}/${root}"
  mkdir -p "$dest"

  for dir in "$repo"/skills/*/; do
    name="$(basename "$dir")"
    target="$dest/$name"
    label="~/${root}/${name}"
    if [ -L "$target" ]; then
      ln -sfn "${dir%/}" "$target"
      echo "updated  $label"
    elif [ -e "$target" ]; then
      echo "conflict $label: $target is a real folder; move it away, then re-run" >&2
    else
      ln -s "${dir%/}" "$target"
      echo "linked   $label"
    fi
  done
done
