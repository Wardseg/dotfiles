#!/usr/bin/env bash
set -e

PROJECTS_ROOT="$HOME/projects"

# Explicit project-name -> folder-name overrides (only needed when
# auto-conversion doesn't match your actual folder name)
declare -A FOLDER_OVERRIDES=(
  # ["Vikunja Project Name"]="folder_name"
)

PROJECT_JSON=$(vja project ls --jsonvja | jq -r '.[] | select(.id > 0) | "\(.id)\t\(.title)"')
SELECTED=$(echo "$PROJECT_JSON" | fzf --prompt="Project> " --with-nth=2 --delimiter="\t")

if [ -z "$SELECTED" ]; then
  echo "No project selected."
  exit 0
fi

PROJECT_ID=$(echo "$SELECTED" | cut -f1)
PROJECT_NAME=$(echo "$SELECTED" | cut -f2)

SESSION=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-')

if [ -n "${FOLDER_OVERRIDES[$PROJECT_NAME]}" ]; then
  FOLDER_NAME="${FOLDER_OVERRIDES[$PROJECT_NAME]}"
else
  FOLDER_NAME="$SESSION"
fi
PROJECT_DIR="${PROJECTS_ROOT}/${FOLDER_NAME}"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  tmux attach -t "$SESSION"
  exit 0
fi

tmux new-session -d -s "$SESSION" -n mail "neomutt"

tmux new-window -t "$SESSION" -n tasks
tmux split-window -v -t "$SESSION:tasks"

tmux send-keys -t "$SESSION:tasks.1" "watch -n 60 \"vja ls -o ${PROJECT_ID} --sort=-urgency\"" C-m

if [ -d "$PROJECT_DIR" ]; then
  tmux send-keys -t "$SESSION:tasks.2" "cd '${PROJECT_DIR}'" C-m
else
  tmux send-keys -t "$SESSION:tasks.2" "echo 'No folder found at ${PROJECT_DIR} — add an override in dashboard.sh'" C-m
fi

tmux rename-window -t "$SESSION:mail" "mail"

tmux select-window -t "$SESSION:tasks"
tmux select-pane -t "$SESSION:tasks.2"

tmux attach -t "$SESSION"
