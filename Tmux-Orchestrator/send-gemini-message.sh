#!/bin/bash
# Enhanced Gemini message sender with agent role detection and multi-framework support

TARGET_SESSION=$1
MESSAGE=$2
TEMPERATURE=${3:-0.7}
MAX_TOKENS=${4:-2048}
PROJECT_NAME=${5:-""}
SPEC_FILE=$6

# 🎯 Agent role detection based on tmux window naming
AGENT_ROLE="engineer"  # Default
if [[ "$TARGET_SESSION" == *":master"* ]]; then
    AGENT_ROLE="master"
elif [[ "$TARGET_SESSION" == *":pm-"* ]]; then
    AGENT_ROLE="project_manager"
elif [[ "$TARGET_SESSION" == *":eng-"* ]]; then
    AGENT_ROLE="engineer"
fi

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

# Ensure log directory exists (fixed path)
mkdir -p log/tmux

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
    echo -e "${BLUE}Multi-Framework Examples:${NC}"
    echo "  $0 orchestrator-master:eng-Django-1 'Create Django API' 0.7 2048 DjangoAPI"
    echo "  $0 orchestrator-master:eng-React-1 'Create React app' 0.7 2048 ReactApp"
    echo "  $0 orchestrator-master:eng-Node-1 'Create Express API' 0.7 2048 NodeAPI"
    echo ""
    echo -e "${BLUE}With Project Specifications:${NC}"
    echo "  $0 orchestrator-master:eng-Flask-1 'Read spec and implement' 0.7 2048 FlaskApp flask_spec.md"
    echo ""
    echo -e "${BLUE}Agent Role Detection:${NC}"
    echo "  • :master → Master Orchestrator (no file creation)"
    echo "  • :pm-* → Project Manager (no file creation)"
    echo "  • :eng-* → Engineer (full file creation)"
    echo ""
    echo -e "${BLUE}Framework Support:${NC}"
    echo "  • Django: models.py, views.py, urls.py, settings.py"
    echo "  • React: App.jsx, components, package.json"
    echo "  • Node.js: server.js, routes.js, package.json"
    echo "  • Flask: app.py, routes.py, models.py"
    echo "  • And many more!"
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

# 🎯 Build command with agent role parameter
if [ -n "$SPEC_FILE" ]; then
    # Check in project_specifications folder first, then current directory
    if [ -f "project_specifications/$SPEC_FILE" ]; then
        SPEC_PATH="project_specifications/$SPEC_FILE"
        log_message "Using specification file: $SPEC_PATH"
        COMMAND="GEMINI_API_KEY='$GEMINI_API_KEY' python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '$SPEC_PATH' '$AGENT_ROLE'"
    elif [ -f "$SPEC_FILE" ]; then
        SPEC_PATH="$SPEC_FILE"
        log_message "Using specification file: $SPEC_PATH"
        COMMAND="GEMINI_API_KEY='$GEMINI_API_KEY' python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '$SPEC_PATH' '$AGENT_ROLE'"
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
    COMMAND="GEMINI_API_KEY='$GEMINI_API_KEY' python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '$PROJECT_NAME' '' '$AGENT_ROLE'"
else
    COMMAND="GEMINI_API_KEY='$GEMINI_API_KEY' python3 ../llm_interface.py '$ESCAPED_MESSAGE' $TEMPERATURE $MAX_TOKENS '' '' '$AGENT_ROLE'"
fi

# Enhanced logging with agent role
log_message "Sending message to $TARGET_SESSION"
log_message "Agent Role: $AGENT_ROLE"
log_message "Target: $TARGET_SESSION, Project: ${PROJECT_NAME:-'none'}, Spec: ${SPEC_FILE:-'none'}"
log_message "Command: $COMMAND"

# Send message using enhanced Gemini interface
if tmux send-keys -t "$TARGET_SESSION" "$COMMAND" C-m; then
    log_message "Command sent successfully to $TARGET_SESSION"

    # Role-specific feedback
    if [ "$AGENT_ROLE" = "master" ]; then
        echo ""
        echo -e "${BLUE}🎛️ Master Orchestrator Mode${NC}"
        echo -e "${YELLOW}💬 Coordination and status updates only${NC}"
        echo -e "${BLUE}📋 No files will be created by master${NC}"
    elif [ "$AGENT_ROLE" = "project_manager" ]; then
        echo ""
        echo -e "${BLUE}👨‍💼 Project Manager Mode${NC}"
        echo -e "${YELLOW}💬 Planning and task coordination${NC}"
        echo -e "${BLUE}📋 No files will be created by PM${NC}"
    elif [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ]; then
        echo ""
        echo -e "${GREEN}🚀 Engineer File Creation Mode Enabled!${NC}"
        echo -e "${BLUE}👨‍💻 Agent Role:${NC} $AGENT_ROLE"
        echo -e "${BLUE}📁 Project files will be created in:${NC} projects/$PROJECT_NAME/"
        echo -e "${BLUE}📝 Logs available in:${NC} log/tmux/ and log/gemini/"

        if [ -n "$SPEC_FILE" ]; then
            echo -e "${BLUE}📋 Using specification:${NC} ${SPEC_PATH:-$SPEC_FILE}"
        fi

        echo ""
        echo -e "${YELLOW}⏳ Processing request... Engineer will:${NC}"
        echo -e "  • Analyze framework requirements (Django/React/Node.js/Flask)"
        echo -e "  • Generate appropriate multi-file structure"
        echo -e "  • Auto-detect file types and naming conventions"
        echo -e "  • Create organized project architecture"
        echo ""
        echo -e "${BLUE}💡 Supported Frameworks:${NC}"
        echo -e "  • Django: Full MVC structure with models, views, URLs"
        echo -e "  • React: Components, JSX, package.json"
        echo -e "  • Node.js: Express server, routes, middleware"
        echo -e "  • Flask: App structure, blueprints, models"
        echo -e "  • Vue.js: Components, SPA structure"
        echo -e "  • And many more!"
    else
        echo ""
        echo -e "${YELLOW}💬 Engineer Chat Mode${NC}"
        echo -e "${BLUE}💡 Tip:${NC} Add a project name to enable multi-file creation"
        echo -e "   Example: $0 $TARGET_SESSION '$MESSAGE' $TEMPERATURE $MAX_TOKENS MyProject"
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
            echo -e "${BLUE}💡 This is normal for complex multi-file projects${NC}"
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
    echo '  $(pwd)/'
    echo '  ├── ../llm_interface.py'
    echo '  ├── project_specifications/'
    echo '  └── projects/'
    exit 1
fi

log_message "Message delivery completed"

# Final summary with agent role info
echo ""
echo -e "${GREEN}✅ Command sent successfully!${NC}"
echo -e "${BLUE}🎭 Agent Role:${NC} $AGENT_ROLE"
if [ -n "$PROJECT_NAME" ] && [ "$PROJECT_NAME" != "" ] && [ "$AGENT_ROLE" = "engineer" ]; then
    echo -e "${BLUE}📊 Monitor progress in tmux session${NC}"
    echo -e "${BLUE}📁 Multi-framework files will appear in: projects/$PROJECT_NAME/${NC}"
fi
