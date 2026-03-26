#!/bin/bash
# Symlink gstack-light skills into ~/.claude/skills/

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="$HOME/.claude/skills"

for skill in office-hours plan-eng-review design-review ship; do
  target="$SKILLS_DIR/$skill"
  if [ -L "$target" ]; then
    echo "Updating symlink: $skill"
    rm "$target"
  elif [ -d "$target" ]; then
    echo "Warning: $target already exists as a directory, skipping (remove it first to install)"
    continue
  fi
  ln -s "$SCRIPT_DIR/skills/$skill" "$target"
  echo "Linked: $skill → $target"
done

echo "Done. Skills available: /office-hours, /plan-eng-review, /design-review, /ship"
