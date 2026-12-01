#!/usr/bin/env bash
# Install tsaskills into an AI agent's skills directory.
# Usage: ./install.sh [--target claude|agents|cursor|opencode|all] [--dir PATH] [--project] [--uninstall]
#   claude    ~/.claude/skills            Claude Code
#   agents    ~/.agents/skills            Codex, Copilot CLI, Gemini CLI and other tools that read the shared alias
#   cursor    ~/.cursor/skills            Cursor
#   opencode  ~/.config/opencode/skills   OpenCode
#   --project installs into the current project (./.claude/skills etc.) instead of your home directory
#   --dir     any other skills directory
set -euo pipefail
ROOT=$(cd "$(dirname "$0")" && pwd)
TARGET=claude DIR='' PROJECT=0 UNINSTALL=0

while [ $# -gt 0 ]; do
  case $1 in
    --target) TARGET=$2; shift 2 ;;
    --dir) DIR=$2; shift 2 ;;
    --project) PROJECT=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 64 ;;
  esac
done

dest_for() {
  local base=$HOME
  [ $PROJECT = 1 ] && base=$PWD
  case $1 in
    claude) echo "$base/.claude/skills" ;;
    agents) echo "$base/.agents/skills" ;;
    cursor) echo "$base/.cursor/skills" ;;
    opencode) if [ $PROJECT = 1 ]; then echo "$base/.opencode/skills"; else echo "$base/.config/opencode/skills"; fi ;;
    *) echo "unknown target: $1 (claude|agents|cursor|opencode|all)" >&2; exit 64 ;;
  esac
}

if [ -n "$DIR" ]; then DESTS=$DIR
elif [ "$TARGET" = all ]; then DESTS="$(dest_for claude) $(dest_for agents) $(dest_for cursor) $(dest_for opencode)"
else DESTS=$(dest_for "$TARGET"); fi

COUNT=$(find "$ROOT/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
for dest in $DESTS; do
  for skill in "$ROOT"/skills/*/; do
    name=$(basename "$skill")
    rm -rf "${dest:?}/$name"
    [ $UNINSTALL = 1 ] && continue
    mkdir -p "$dest"
    cp -R "$skill" "$dest/$name"
  done
  if [ $UNINSTALL = 1 ]; then echo "✓ removed tsaskills from $dest"; else echo "✓ installed $COUNT skills → $dest"; fi
done
[ $UNINSTALL = 1 ] || echo "Restart your agent, then ask it to build or change something: secure-by-default activates on its own."
