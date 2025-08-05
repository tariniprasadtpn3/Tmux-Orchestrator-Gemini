#!/bin/bash
# create-project.sh - Quick project creator for Gemini Tmux Orchestrator
# Usage: ./create-project.sh <project_name> <description> [spec_file]

PROJECT_NAME=$1
DESCRIPTION=$2
SPEC_FILE=$3

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ -z "$PROJECT_NAME" ] || [ -z "$DESCRIPTION" ]; then
    echo -e "${BLUE}Usage:${NC} $0 <project_name> <description> [spec_file]"
    echo ""
    echo -e "${BLUE}Examples:${NC}"
    echo "  $0 password_gen 'Create a secure password generator'"
    echo "  $0 web_dashboard 'Build a monitoring dashboard' dashboard_spec.md"
    exit 1
fi

echo -e "${GREEN}🚀 Creating project: $PROJECT_NAME${NC}"
echo -e "${BLUE}📝 Description: $DESCRIPTION${NC}"

# Create or attach to orchestrator session
SESSION_NAME="gemini-orchestrator"
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    echo -e "${YELLOW}Creating new orchestrator session...${NC}"
    tmux new-session -d -s "$SESSION_NAME" -n "orchestrator"
    tmux send-keys -t "$SESSION_NAME:orchestrator" "cd $(pwd)" Enter
    tmux send-keys -t "$SESSION_NAME:orchestrator" "export GEMINI_API_KEY=$GEMINI_API_KEY" Enter
    sleep 2
fi

# Create project manager window
PM_WINDOW="${PROJECT_NAME}-pm"
if ! tmux list-windows -t "$SESSION_NAME" -F "#{window_name}" | grep -q "^${PM_WINDOW}$" 2>/dev/null; then
    echo -e "${YELLOW}Creating project manager window: $PM_WINDOW${NC}"
    tmux new-window -t "$SESSION_NAME" -n "$PM_WINDOW"
    tmux send-keys -t "$SESSION_NAME:$PM_WINDOW" "cd $(pwd)" Enter
    tmux send-keys -t "$SESSION_NAME:$PM_WINDOW" "export GEMINI_API_KEY=$GEMINI_API_KEY" Enter
fi

# Send project creation command
if [ -n "$SPEC_FILE" ]; then
    ../send-gemini-message.sh "$SESSION_NAME:$PM_WINDOW" "You are a Project Manager. $DESCRIPTION" 0.7 2048 "$PROJECT_NAME" "$SPEC_FILE"
else
    ../send-gemini-message.sh "$SESSION_NAME:$PM_WINDOW" "You are a Project Manager. $DESCRIPTION. Create all necessary files and structure for this project." 0.7 2048 "$PROJECT_NAME"
fi

echo ""
echo -e "${GREEN}✅ Project setup initiated!${NC}"
echo -e "${BLUE}📁 Files will be created in: projects/$PROJECT_NAME/${NC}"
echo -e "${BLUE}🔍 To monitor progress: tmux attach -t $SESSION_NAME${NC}"
echo -e "${BLUE}📊 To switch to PM window: Ctrl+B, then type ':select-window -t $PM_WINDOW'${NC}"
