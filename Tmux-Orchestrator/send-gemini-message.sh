#!/bin/bash
# Enhanced Gemini message sender with file creation support

TARGET_SESSION=$1
MESSAGE=$2
TEMPERATURE=${3:-0.7}
MAX_TOKENS=${4:-2048}
PROJECT_NAME=${5:-""}
SPEC_FILE=$6

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> tmux_orchestrator.log
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1" >> tmux_orchestrator.log
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warning() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1" >> tmux_orchestrator.log
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

show_usage() {
    echo -e "${BLUE}Usage:${NC} $0 <session:window> <message> [temperature] [max_tokens] [project_name] [spec_file]"
    echo ""
    echo -e "${BLUE}Examples:${NC}"
    echo "  $0 orchestrator:0 'Create a password generator' 0.7 2048 password_gen"
    echo "  $0 orchestrator:1 'Read spec and implement' 0.7 2048 web_app spec.md"
    echo "  $0 backend:0 'Create API endpoints' 0.7 2048 api_project"
    echo ""
    echo -e "${BLUE}File Creation Examples:${NC}"
    echo "  $0 orchestrator:0 'Build Flask app' 0.7 2048 web_project"
    echo "  $0 orchestrator:1 'Implement from spec' 0.7 2048 dashboard dashboard_spec.md"
    echo ""
    echo -e "${BLUE}Features:${NC}"
    echo "  -  Automatic project folder creation in projects/"
    echo "  -  Smart file type detection and saving (.py, .js, .html, etc.)"
    echo "  -  Markdown spec file integration"
    echo "  -  Rate limiting and error handling"
    echo "  -  Comprehensive logging"
}

if [ -z "$TARGET_SESSION" ] || [ -z "$MESSAGE" ]; then
    log_error "Missing required parameters"
    show_usage
    exit 1
fi

# Validate session exists
SESSION_NAME=$(echo "$TARGET_SESSION" | cut -d':' -f1)
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    log_error "Session '$SESSION_NAME' does not exist"
    echo -e "${YELLOW}Available sessions:${NC}"
    tmux list-sessions 2>/dev/null || echo "No tmux sessions found"
    exit 1
fi

# Validate window exists
WINDOW_INDEX=$(echo "$TARGET_SESSION" | cut -d':' -f2)
if ! tmux list-windows -t "$SESSION_NAME" -F "#{window_index}" | grep -q "^${WINDOW_INDEX}$" 2>/dev/null; then
    log_warning "Window $WINDOW_INDEX may not exist in session $SESSION_NAME"
    echo -e "${YELLOW}Available windows in $SESSION_NAME:${NC}"
    tmux list-windows -t "$SESSION_NAME" -F "#{window_index}: #{window_name}" 2>/dev/null || echo "Could not list windows"
fi

# Escape message for shell safety
ESCAPED_MESSAGE=$(printf '%s\n' "$MESSAGE" | sed 's/[\"]/\\&/g')

# Build the command with file creation support
if [ -n "$SPEC_FILE" ]; then
    if [ ! -f "$SPEC_FILE" ]; then
        log_error "Specification file '$SPEC_FILE' not found"
        echo -e "${YELLOW}Current directory contents:${NC}"
        ls -la *.md 2>/dev/null || echo "No .md files found in current directory"
        exit 1
    fi
    log_message "Using specification file: $SPEC_FILE"
    COMMAND="python3 llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '$SPEC_FILE'"
elif [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
    COMMAND="python3 llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME'"
else
    COMMAND="python3 llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS"
fi

log_message "Sending message to $TARGET_SESSION"
if [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
    log_message "Project: $PROJECT_NAME"
fi
log_message "Command: $COMMAND"

# Send message using enhanced Gemini interface
if tmux send-keys -t "$TARGET_SESSION" "$COMMAND" C-m; then
    log_message "Command sent successfully to $TARGET_SESSION"

    # Show helpful information
    if [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
        echo ""
        echo -e "${GREEN}🚀 File Creation Mode Enabled!${NC}"
        echo -e "${BLUE}📁 Project files will be created in:${NC} projects/$PROJECT_NAME/"
        echo -e "${BLUE}📝 Logs available in:${NC} tmux_orchestrator.log and gemini_orchestrator.log"

        if [ -n "$SPEC_FILE" ]; then
            echo -e "${BLUE}📋 Using specification:${NC} $SPEC_FILE"
        fi

        echo ""
        echo -e "${YELLOW}⏳ Processing request... Gemini will:${NC}"
        echo -e "  -  Read your prompt/specification"
        echo -e "  -  Generate complete code files"
        echo -e "  -  Automatically detect file types (.py, .js, .html, etc.)"
        echo -e "  -  Create organized project structure"
        echo ""
        echo -e "${BLUE}💡 Tips:${NC}"
        echo -e "  -  Use 'tmux attach -t $SESSION_NAME' to view the response"
        echo -e "  -  Check 'projects/$PROJECT_NAME/' for generated files"
        echo -e "  -  Generated files will have proper extensions automatically"
    else
        echo ""
        echo -e "${YELLOW}💬 Chat Mode:${NC} Response will be displayed in tmux session"
        echo -e "${BLUE}💡 Tip:${NC} Add a project name to enable file creation"
        echo -e "   Example: $0 $TARGET_SESSION '$MESSAGE' $TEMPERATURE $MAX_TOKENS my_project"
    fi

    # Wait for processing with timeout
    TIMEOUT=30
    COUNTER=0

    while [ $COUNTER -lt $TIMEOUT ]; do
        # Check if command is still running (basic check)
        sleep 1
        COUNTER=$((COUNTER + 1))

        # You could add more sophisticated checking here
        if [ $COUNTER -eq $TIMEOUT ]; then
            log_warning "Command may be taking longer than expected"
            echo -e "${YELLOW}⚠️  Processing is taking longer than usual${NC}"
            echo -e "${BLUE}💡 This is normal for complex requests or file creation${NC}"
            break
        fi
    done

else
    log_error "Failed to send command to $TARGET_SESSION"
    echo ""
    echo -e "${RED}Troubleshooting:${NC}"
    echo -e "-  Check if tmux session exists: tmux list-sessions"
    echo -e "-  Check if window exists: tmux list-windows -t $SESSION_NAME"
    echo -e "-  Verify llm_interface.py is in current directory"
    echo -e "-  Ensure GEMINI_API_KEY is set: echo \$GEMINI_API_KEY"
    exit 1
fi

log_message "Message delivery completed"

# Final summary
echo ""
echo -e "${GREEN}✅ Command sent successfully!${NC}"
if [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
    echo -e "${BLUE}📊 Monitor progress and results in tmux session${NC}"
    echo -e "${BLUE}📁 Files will appear in: projects/$PROJECT_NAME/${NC}"
fi
