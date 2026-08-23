#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECTS_ROOT="$HOME/projects"

usage() {
  echo "Usage: project new <name>   Create a new Vikunja project + folder, then open dashboard"
  echo "       project open <name>  Open dashboard for an existing project (fuzzy name match)"
  exit 1
}

resolve_project_id() {
  local ref="$1"
  if [[ "$ref" =~ ^[0-9]+$ ]]; then
    echo "$ref"
    return
  fi
  local normalized_ref
  normalized_ref=$(echo "$ref" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')
  vja project ls --jsonvja | jq -r --arg name "$normalized_ref" \
    '.[] | select(.id > 0) | select((.title | ascii_downcase | gsub("[ _]"; "-")) | contains($name)) | .id' | head -1
}

CMD="$1"
shift || true
NAME="$*"

if [ -z "$CMD" ] || [ -z "$NAME" ]; then
  usage
fi

case "$CMD" in
new)
  echo "Creating Vikunja project: $NAME"
  RESULT=$(vja project add "$NAME")
  echo "$RESULT"
  PROJECT_ID=$(echo "$RESULT" | grep -oE '[0-9]+$')

  if [ -z "$PROJECT_ID" ]; then
    echo "Could not determine new project ID from output."
    exit 1
  fi

  FOLDER_NAME=$(echo "$NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]_-')
  PROJECT_DIR="${PROJECTS_ROOT}/${FOLDER_NAME}"

  mkdir -p "$PROJECT_DIR"
  echo "Created folder: $PROJECT_DIR"

  "$SCRIPT_DIR/lib/launch-dashboard.sh" "$PROJECT_ID" "$NAME"
  ;;
open)
  PROJECT_ID=$(resolve_project_id "$NAME")

  if [ -z "$PROJECT_ID" ]; then
    echo "No project found matching: $NAME"
    exit 1
  fi

  PROJECT_NAME=$(vja project ls --jsonvja | jq -r --arg id "$PROJECT_ID" \
    '.[] | select((.id | tostring) == $id) | .title')

  "$SCRIPT_DIR/lib/launch-dashboard.sh" "$PROJECT_ID" "$PROJECT_NAME"
  ;;
*)
  usage
  ;;
esac
