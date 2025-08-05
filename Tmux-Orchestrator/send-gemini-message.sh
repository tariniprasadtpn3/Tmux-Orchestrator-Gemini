#!/bin/bash
# Enhanced Gemini message sender with file creation support and organized folder structure

TARGET_SESSION=$1
MESSAGE=$2
TEMPERATURE=${3:-0.7}
MAX_TOKENS=${4:-2048}
PROJECT_NAME=${5:-""}
SPEC_FILE=$6

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

# Ensure log directory exists
mkdir -p ../log/tmux

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> log/tmux/tmux_orchestrator.log
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1" >> log/tmux/tmux_orchestrator.log
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warning() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1" >> log/tmux/tmux_orchestrator.log
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

show_usage() {
    echo -e "${BLUE}Usage:${NC} $0 <session:window> <message> [temperature] [max_tokens] [project_name] [spec_file]"
    echo ""
    echo -e "${BLUE}Basic Examples:${NC}"
    echo "  $0 orchestrator-master:0 'Create a password generator' 0.7 2048 password_gen"
    echo "  $0 orchestrator-master:1 'Status update please' 0.7 1024"
    echo ""
    echo -e "${BLUE}With Project Specifications:${NC}"
    echo "  $0 orchestrator-master:1 'Read spec and implement' 0.7 2048 web_app web_app_spec.md"
    echo "  $0 orchestrator-master:2 'Implement from spec' 0.7 4096 dashboard dashboard_spec.md"
    echo ""
    echo -e "${BLUE}File Creation Mode:${NC}"
    echo "  • Add project_name (5th parameter) to enable file creation"
    echo "  • Spec files automatically searched in project_specifications/"
    echo "  • Generated files saved in projects/<project_name>/"
    echo ""
    echo -e "${BLUE}Features:${NC}"
    echo "  • Automatic project folder creation in projects/"
    echo "  • Smart file type detection (.py, .js, .html, etc.)"
    echo "  • Organized spec file management"
    echo "  • Rate limiting and comprehensive logging"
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

# Build command with enhanced spec file handling
if [ -n "$SPEC_FILE" ]; then
    # Check in project_specifications folder first, then current directory
    if [ -f "project_specifications/$SPEC_FILE" ]; then
        SPEC_PATH="project_specifications/$SPEC_FILE"
        log_message "Using specification file: $SPEC_PATH"
        COMMAND="python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '$SPEC_PATH'"
    elif [ -f "$SPEC_FILE" ]; then
        SPEC_PATH="$SPEC_FILE"
        log_message "Using specification file: $SPEC_PATH"
        COMMAND="python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '$SPEC_PATH'"
    else
        log_error "Specification file '$SPEC_FILE' not found"
        echo -e "${YELLOW}Searched in:${NC}"
        echo "  - project_specifications/$SPEC_FILE"
        echo "  - ./$SPEC_FILE"
        echo -e "${YELLOW}Available specs:${NC}"
        ls -la project_specifications/*.md 2>/dev/null || echo "No .md files found in project_specifications/"
        exit 1
    fi
elif [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
    COMMAND="python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME'"
else
    COMMAND="python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS"
fi

# Enhanced logging
log_message "Sending message to $TARGET_SESSION"
log_message "Target: $TARGET_SESSION, Project: ${PROJECT_NAME:-'none'}, Spec: ${SPEC_FILE:-'none'}"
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
        echo -e "${BLUE}📝 Logs available in:${NC} log/tmux/ and log/gemini/"

        if [ -n "$SPEC_FILE" ]; then
            echo -e "${BLUE}📋 Using specification:${NC} ${SPEC_PATH:-$SPEC_FILE}"
        fi

        echo ""
        echo -e "${YELLOW}⏳ Processing request... Gemini will:${NC}"
        echo -e "  • Read your prompt/specification"
        echo -e "  • Generate complete code files"
        echo -e "  • Automatically detect file types (.py, .js, .html, etc.)"
        echo -e "  • Create organized project structure"
        echo ""
        echo -e "${BLUE}💡 Tips:${NC}"
        echo -e "  • Use 'tmux attach -t $SESSION_NAME' to view the response"
        echo -e "  • Check 'projects/$PROJECT_NAME/' for generated files"
        echo -e "  • Monitor logs: 'tail -f log/tmux/tmux_orchestrator.log'"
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
        sleep 1
        COUNTER=$((COUNTER + 1))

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
    echo -e "${RED}🔧 Troubleshooting Guide:${NC}"
    echo -e "• Check tmux sessions: ${BLUE}tmux list-sessions${NC}"
    echo -e "• Check windows: ${BLUE}tmux list-windows -t $SESSION_NAME${NC}"
    echo -e "• Verify interface: ${BLUE}ls -la llm_interface.py${NC}"
    echo -e "• Check API key: ${BLUE}echo \$GEMINI_API_KEY${NC}"
    echo -e "• View logs: ${BLUE}tail -f log/tmux/tmux_orchestrator.log${NC}"
    echo ""
    echo -e "${YELLOW}📁 Expected structure:${NC}"
    echo "  $(pwd)/"
    echo "  ├── ../llm_interface.py"
    echo "  ├── project_specifications/"
    echo "  └── projects/"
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
