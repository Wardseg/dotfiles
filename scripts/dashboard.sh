#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PROJECT_JSON=$(vja project ls --jsonvja | jq -r '.[] | select(.id > 0) | "\(.id)\t\(.title)"')
SELECTED=$(echo "$PROJECT_JSON" | fzf --prompt="Project> " --with-nth=2 --delimiter="\t")

if [ -z "$SELECTED" ]; then
  echo "No project selected."
  exit 0
fi

PROJECT_ID=$(echo "$SELECTED" | cut -f1)
PROJECT_NAME=$(echo "$SELECTED" | cut -f2)

"$SCRIPT_DIR/lib/launch-dashboard.sh" "$PROJECT_ID" "$PROJECT_NAME"
