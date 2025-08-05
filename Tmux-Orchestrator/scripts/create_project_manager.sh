#!/bin/bash
# Fixed create_project_manager.sh with absolute paths

TMUX_SESSION=$1
PROJECT_NAME=$2
PROJECT_SPEC=$3

if [ -z "$TMUX_SESSION" ] || [ -z "$PROJECT_NAME" ]; then
    echo "Usage: $0 <tmux_session> <project_name> [project_spec_file]"
    exit 1
fi

PM_WINDOW="pm-$PROJECT_NAME"

# Calculate absolute path to root directory
BASE_PATH=$(dirname $(dirname $(realpath "$0")))

tmux new-window -t "$TMUX_SESSION" -n "$PM_WINDOW"
tmux send-keys -t "$TMUX_SESSION:$PM_WINDOW" "cd $BASE_PATH" C-m
tmux send-keys -t "$TMUX_SESSION:$PM_WINDOW" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

# Use absolute paths for all file access
PM_ROLE=$(cat "$BASE_PATH/roles/project_manager.md")

if [ -n "$PROJECT_SPEC" ] && [ -f "$BASE_PATH/project_specifications/$PROJECT_SPEC" ]; then
    SPEC_CONTENT=$(cat "$BASE_PATH/project_specifications/$PROJECT_SPEC")
    PM_PROMPT="You are a PROJECT MANAGER for project: $PROJECT_NAME.

ROLE DEFINITION:
$PM_ROLE

PROJECT SPECIFICATION:
$SPEC_CONTENT

Break down the project into engineer tasks.
Create engineer windows as needed.
Assign tasks and schedule check-ins.
Report progress to master orchestrator session.
Current session: $TMUX_SESSION:$PM_WINDOW"
else
    PM_PROMPT="You are a PROJECT MANAGER for project: $PROJECT_NAME.

ROLE DEFINITION:
$PM_ROLE

Wait for project spec to be provided.
Current session: $TMUX_SESSION:$PM_WINDOW"
fi

# Use absolute path for send-gemini-message.sh
"$BASE_PATH/send-gemini-message.sh" "$TMUX_SESSION:$PM_WINDOW" "$PM_PROMPT" 0.7 2048 "$PROJECT_NAME"

echo "Project Manager window '$PM_WINDOW' created in session '$TMUX_SESSION'"
