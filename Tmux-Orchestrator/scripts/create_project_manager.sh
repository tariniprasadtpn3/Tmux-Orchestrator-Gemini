#!/bin/bash
# Fixed: Use actual project name only for PM initialization

TMUX_SESSION=$1
PROJECT_NAME=$2
PROJECT_SPEC=$3

if [ -z "$TMUX_SESSION" ] || [ -z "$PROJECT_NAME" ]; then
    echo "Usage: $0 <tmux_session> <project_name> [project_spec_file]"
    exit 1
fi

PM_WINDOW="pm-$PROJECT_NAME"
tmux new-window -t "$TMUX_SESSION" -n "$PM_WINDOW"
tmux send-keys -t "$TMUX_SESSION:$PM_WINDOW" "cd $(pwd)" C-m
tmux send-keys -t "$TMUX_SESSION:$PM_WINDOW" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

PM_ROLE=$(cat roles/project_manager.md)

if [ -n "$PROJECT_SPEC" ] && [ -f "project_specifications/$PROJECT_SPEC" ]; then
    SPEC_CONTENT=$(cat "project_specifications/$PROJECT_SPEC")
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

./send-gemini-message.sh "$TMUX_SESSION:$PM_WINDOW" "$PM_PROMPT" 0.7 2048 "$PROJECT_NAME"

echo "Project Manager window '$PM_WINDOW' created in session '$TMUX_SESSION'"
