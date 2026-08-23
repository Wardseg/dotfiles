#!/usr/bin/env bash
set -e

# --- Vikunja API config (for operations vja doesn't support, e.g. label removal) ---
VIKUNJA_API_URL="https://task.geoduck.dev/api/v1"
VJA_TOKEN_FILE="$HOME/.config/vja/token.json"

get_vja_token() {
  jq -r '.token' "$VJA_TOKEN_FILE"
}

remove_label() {
  local task_id="$1"
  local label_id="$2"
  local token
  token=$(get_vja_token)
  curl -s -X DELETE "${VIKUNJA_API_URL}/tasks/${task_id}/labels/${label_id}" \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: application/json" \
    -d '{}' >/dev/null
}

get_label_id() {
  local label_name="$1"
  vja label ls --jsonvja | jq -r --arg name "$label_name" \
    '.[] | select(.title == $name) | .id' | head -1
}

# --- Label -> Bucket title mapping (consistent across all your projects) ---
declare -A LABEL_BUCKET_TITLE=(
  ["todo"]="To-Do"
  ["doing"]="Doing"
  ["done"]="Done"
)

# --- Resolve a project reference (name or id) to a numeric project id ---
resolve_project_id() {
  local ref="$1"
  if [[ "$ref" =~ ^[0-9]+$ ]]; then
    echo "$ref"
    return
  fi
  vja project ls --jsonvja | jq -r --arg name "$ref" \
    '.[] | select(.id > 0) | select(.title | ascii_downcase | contains($name | ascii_downcase)) | .id' | head -1
}

# --- Detect project from current tmux session name, fallback to Inbox (id 1) ---
detect_project_id() {
  if [ -n "$TMUX" ]; then
    SESSION_NAME=$(tmux display-message -p '#S' 2>/dev/null || echo "")
    if [ -n "$SESSION_NAME" ]; then
      MATCH_ID=$(vja project ls --jsonvja | jq -r --arg name "$SESSION_NAME" \
        '.[] | select(.id > 0) | select((.title | ascii_downcase | gsub("[ _]"; "-")) == $name) | .id' | head -1)
      if [ -n "$MATCH_ID" ]; then
        echo "$MATCH_ID"
        return
      fi
    fi
  fi
  echo "1" # Inbox fallback
}

# --- Resolve a bucket id in a given project, by label name ---
resolve_bucket_id() {
  local project_id="$1"
  local label="$2"
  local bucket_title="${LABEL_BUCKET_TITLE[$label]}"

  if [ -z "$bucket_title" ]; then
    return # unknown label, no bucket mapping
  fi

  vja bucket ls -o "$project_id" --jsonvja | jq -r --arg title "$bucket_title" \
    '.[] | select(.title == $title) | .id' | head -1
}

usage() {
  cat <<EOF
Usage:
  task new "title" [flags]     Create a task (default label: todo)
  task done <id>                Mark task complete, remove todo/doing label, label -> done, bucket -> Done
  task list [flags]             List tasks, sorted by urgency (default)

Flags for 'new':
  --in TEXT             Project override (name or id). Default: auto-detect from tmux session, else Inbox
  -l, --label TEXT       Label (default: todo). Also sets Kanban bucket to match.
  -n, --note TEXT
  -p, --prio INTEGER
  -d, --due TEXT
  --start TEXT
  --end TEXT
  -f, --favorite
  -r, --reminder TEXT
  -A, --assignee TEXT

Flags for 'list':
  --in TEXT              Project override (name or id). Default: auto-detect
  (any other flag is passed through to 'vja ls', e.g. -l, --all, --due)
EOF
  exit 1
}

CMD="$1"
shift || true

case "$CMD" in
new)
  [ -z "$1" ] && usage
  TITLE="$1"
  shift

  PROJECT_REF=""
  LABEL="todo"
  ARGS=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --in)
      PROJECT_REF="$2"
      shift 2
      ;;
    -l | --label)
      LABEL="$2"
      shift 2
      ;;
    *)
      ARGS+=("$1")
      shift
      ;;
    esac
  done

  if [ -n "$PROJECT_REF" ]; then
    PROJECT_ID=$(resolve_project_id "$PROJECT_REF")
  else
    PROJECT_ID=$(detect_project_id)
  fi

  if [ -z "$PROJECT_ID" ]; then
    echo "Could not resolve project. Use --in <name or id>."
    exit 1
  fi

  RESULT=$(vja add "$TITLE" -o "$PROJECT_ID" -l "$LABEL" --force-create -v "${ARGS[@]}")
  echo "$RESULT"

  TASK_ID=$(echo "$RESULT" | grep -oE '[0-9]+' | head -1)
  BUCKET_ID=$(resolve_bucket_id "$PROJECT_ID" "$LABEL")

  if [ -n "$TASK_ID" ] && [ -n "$BUCKET_ID" ]; then
    vja edit "$TASK_ID" --bucket-id "$BUCKET_ID" -q
  else
    echo "Warning: could not auto-place task in bucket (task_id=$TASK_ID, bucket_id=$BUCKET_ID)"
  fi
  ;;

done)
  TASK_ID="$1"
  [ -z "$TASK_ID" ] && usage

  # Get current labels on the task
  CURRENT_LABELS=$(vja show "$TASK_ID" --jsonvja | jq -r '.label_objects[].title')

  PROJECT_ID=$(vja show "$TASK_ID" --jsonvja | jq -r '.project.id')

  # Remove todo/doing labels if present
  for OLD_LABEL in todo doing; do
    if echo "$CURRENT_LABELS" | grep -qx "$OLD_LABEL"; then
      OLD_LABEL_ID=$(get_label_id "$OLD_LABEL")
      remove_label "$TASK_ID" "$OLD_LABEL_ID"
    fi
  done

  vja toggle "$TASK_ID"
  vja edit "$TASK_ID" -l done --force-create -q

  BUCKET_ID=$(resolve_bucket_id "$PROJECT_ID" "done")
  if [ -n "$BUCKET_ID" ]; then
    vja edit "$TASK_ID" --bucket-id "$BUCKET_ID" -q
  fi

  echo "Task $TASK_ID marked done."
  ;;

list)
  PROJECT_REF=""
  ARGS=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --in)
      PROJECT_REF="$2"
      shift 2
      ;;
    *)
      ARGS+=("$1")
      shift
      ;;
    esac
  done

  if [ -n "$PROJECT_REF" ]; then
    PROJECT_ID=$(resolve_project_id "$PROJECT_REF")
  else
    PROJECT_ID=$(detect_project_id)
  fi

  vja ls -o "$PROJECT_ID" --sort=-urgency "${ARGS[@]}"
  ;;

*)
  usage
  ;;
esac
