#!/bin/bash
# create_project_session.sh - Create dedicated session for large projects

PROJECT_NAME=$1
PROJECT_SPEC=$2

if [ -z "$PROJECT_NAME" ]; then
    echo "Usage: $0 <project_name> [project_spec.md]"
    exit 1
fi

SESSION_NAME="project-$PROJECT_NAME"

# Create dedicated project session
tmux new-session -d -s "$SESSION_NAME" -n "pm-$PROJECT_NAME"
tmux send-keys -t "$SESSION_NAME:pm-$PROJECT_NAME" "cd $(pwd)" C-m
tmux send-keys -t "$SESSION_NAME:pm-$PROJECT_NAME" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

# Initialize project manager
PM_ROLE=$(cat project_manager.md)

if [ -n "$PROJECT_SPEC" ] && [ -f "$PROJECT_SPEC" ]; then
    SPEC_CONTENT=$(cat "$PROJECT_SPEC")
    PM_PROMPT="You are PROJECT MANAGER for: $PROJECT_NAME (Dedicated Session)

ROLE DEFINITION:
$PM_ROLE

PROJECT SPECIFICATION:
$SPEC_CONTENT

You have a dedicated tmux session: $SESSION_NAME
1. Create engineer windows in this session
2. Assign tasks to engineers
3. Report progress to orchestrator-master session
4. Coordinate within this project team

Start by creating your first engineer window."
else
    PM_PROMPT="You are PROJECT MANAGER for: $PROJECT_NAME (Dedicated Session)

ROLE DEFINITION:
$PM_ROLE

Dedicated session: $SESSION_NAME
Waiting for project specification."
fi

../send-gemini-message.sh "$SESSION_NAME:pm-$PROJECT_NAME" "$PM_PROMPT" 0.7 2048 "$PROJECT_NAME"

echo "✅ Created dedicated project session: $SESSION_NAME"
echo "📋 To access: tmux attach -t $SESSION_NAME"
