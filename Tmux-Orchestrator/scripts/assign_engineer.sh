#!/bin/bash
# Fixed assign_engineer.sh with absolute paths

PM_SESSION=$1
PROJECT_NAME=$2
TASK_DESCRIPTION=$3
ENGINEER_NUM=${4:-1}

if [ -z "$PM_SESSION" ] || [ -z "$PROJECT_NAME" ] || [ -z "$TASK_DESCRIPTION" ]; then
    echo "Usage: $0 <pm_session:window> <project_name> <task_description> [engineer_number]"
    exit 1
fi

ENGINEER_WINDOW="eng-$PROJECT_NAME-$ENGINEER_NUM"
SESSION_NAME=$(echo "$PM_SESSION" | cut -d':' -f1)

# Capture absolute path to root directory
BASE_PATH=$(pwd)

tmux new-window -t "$SESSION_NAME" -n "$ENGINEER_WINDOW"
tmux send-keys -t "$SESSION_NAME:$ENGINEER_WINDOW" "cd $BASE_PATH" C-m
tmux send-keys -t "$SESSION_NAME:$ENGINEER_WINDOW" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

# FIXED: Use absolute path for roles
ENGINEER_ROLE=$(cat "$BASE_PATH/roles/engineer.md")

TASK_ASSIGNMENT="You are ENGINEER #$ENGINEER_NUM for project: $PROJECT_NAME

ROLE DEFINITION:
$ENGINEER_ROLE

TASK ASSIGNED BY PROJECT MANAGER:
$TASK_DESCRIPTION

INSTRUCTIONS:
1. Implement the task using your updated llm_interface.py
2. Save deliverables in projects/$PROJECT_NAME/ folder
3. Report completion to PM: $PM_SESSION
4. Use file creation mode for all outputs

Current session: $SESSION_NAME:$ENGINEER_WINDOW
Begin implementation now."

# FIXED: Use absolute path for send-gemini-message.sh
"$BASE_PATH/send-gemini-message.sh" "$SESSION_NAME:$ENGINEER_WINDOW" "$TASK_ASSIGNMENT" 0.7 2048 "$PROJECT_NAME"

echo "✅ Engineer $ENGINEER_NUM assigned to $PROJECT_NAME"
echo "📋 Window: $SESSION_NAME:$ENGINEER_WINDOW"
