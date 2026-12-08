#!/usr/bin/env bash
# Usage: launch-dashboard.sh <project_id> <project_name>
set -e

PROJECTS_ROOT="$HOME/projects"

declare -A FOLDER_OVERRIDES=(
  # ["Vikunja Project Name"]="folder_name"
)

PROJECT_ID="$1"
PROJECT_NAME="$2"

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

# Fall back to $HOME if the project folder doesn't exist
WORKDIR="$PROJECT_DIR"
[ -d "$WORKDIR" ] || WORKDIR="$HOME"

# Left top: task list (the session's first pane)
TASKS_PANE=$(tmux new-session -d -s "$SESSION" -n main -x "$(tput cols)" -y "$(tput lines)" -c "$WORKDIR" -P -F '#{pane_id}')

# Right 60%: nvim
NVIM_PANE=$(tmux split-window -h -l 60% -t "$TASKS_PANE" -c "$WORKDIR" -P -F '#{pane_id}')

# Left bottom: terminal in the project root
SHELL_PANE=$(tmux split-window -v -t "$TASKS_PANE" -c "$WORKDIR" -P -F '#{pane_id}')

tmux set-window-option -t "$TASKS_PANE" automatic-rename off

tmux send-keys -t "$TASKS_PANE" "watch -n 15 \"vja ls -o ${PROJECT_ID} --sort=-urgency\"" C-m
tmux send-keys -t "$NVIM_PANE" "nvim" C-m

if [ ! -d "$PROJECT_DIR" ]; then
  tmux send-keys -t "$SHELL_PANE" "echo 'No folder found at ${PROJECT_DIR}'" C-m
fi

tmux select-pane -t "$NVIM_PANE"
tmux attach -t "$SESSION"
