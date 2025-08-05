#!/bin/bash
# Enhanced setup script for Gemini Tmux Orchestrator
set -e  # Exit on any error

# Readonly color codes for consistency
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

print_status() {
    echo -e "${BLUE}[SETUP]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Help flag support
if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    cat << EOF
Usage: $0

This script sets up the Gemini Tmux Orchestrator environment including:
- Dependency checking (Python 3.9+, tmux, pip3)
- Virtual environment creation
- Python package installation
- API key configuration
- Directory structure creation
- Permission setup

Requirements:
- Python 3.9 or higher
- tmux terminal multiplexer
- pip3 package manager
- Gemini API key (optional during setup)

EOF
    exit 0
fi

echo "🔧 Setting up Enhanced Tmux-Orchestrator for Gemini..."

# Check dependencies with version validation
print_status "Checking dependencies..."

if ! command -v python3 &> /dev/null; then
    print_error "python3 not found. Please install Python 3.9+."
    exit 1
fi

PYTHON_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
if (( $(echo "$PYTHON_VERSION < 3.9" | bc -l) )); then
    print_error "Python $PYTHON_VERSION found, but 3.9+ required."
    exit 1
fi
print_success "Python $PYTHON_VERSION found"

if ! command -v tmux &> /dev/null; then
    print_error "tmux not found. Please install tmux."
    exit 1
fi

TMUX_VERSION=$(tmux -V | cut -d' ' -f2)
print_success "tmux $TMUX_VERSION found"

if ! command -v pip3 &> /dev/null; then
    print_error "pip3 not found. Please install pip."
    exit 1
fi

# Enhanced virtual environment setup
print_status "Setting up Python environment..."
if [ ! -d "venv" ]; then
    python3 -m venv venv
    print_success "Virtual environment created"
fi

# Activate virtual environment with better error handling
if source venv/bin/activate 2>/dev/null; then
    print_success "Virtual environment activated"
else
    print_warning "Could not activate virtual environment, using system Python"
fi

# Install Python dependencies
print_status "Installing Python dependencies..."
if pip3 install requests > /dev/null 2>&1; then
    print_success "Python dependencies installed"
else
    print_error "Failed to install Python dependencies"
    exit 1
fi

# Enhanced permission setup for organized structure
print_status "Setting up script permissions..."
chmod +x *.sh 2>/dev/null
chmod +x *.py 2>/dev/null
chmod +x scripts/*.sh 2>/dev/null || print_warning "No scripts/ directory found"
print_success "Script permissions set"

# Enhanced API key configuration
print_status "Checking API configuration..."
if [ -z "$GEMINI_API_KEY" ]; then
    print_warning "GEMINI_API_KEY not set."
    cat << EOF

${YELLOW}To get your free Gemini API key:${NC}
1. Go to: https://aistudio.google.com
2. Click 'Get API Key'
3. Create a new API key
4. Run: export GEMINI_API_KEY='your_key_here'
5. Add it to your ~/.bashrc or ~/.zshrc for persistence

EOF
    read -p "Do you want to set the API key now? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        read -s -p "Enter your Gemini API key: " API_KEY
        echo
        export GEMINI_API_KEY="$API_KEY"

        # Smart shell detection and API key persistence
        if [ -f ~/.zshrc ] && [[ $SHELL == *"zsh"* ]]; then
            echo "export GEMINI_API_KEY='$API_KEY'" >> ~/.zshrc
            print_success "API key set and added to ~/.zshrc"
        elif [ -f ~/.bashrc ]; then
            echo "export GEMINI_API_KEY='$API_KEY'" >> ~/.bashrc
            print_success "API key set and added to ~/.bashrc"
        else
            print_warning "API key set for this session only. Add to your shell config manually."
        fi
    fi
else
    print_success "GEMINI_API_KEY is configured"
fi

# Test Gemini connection
print_status "Testing Gemini connection..."
if [ -n "$GEMINI_API_KEY" ]; then
    TEST_RESULT=$(python3 llm_interface.py "Hello! Please confirm the enhanced setup is working. Just respond with 'Setup confirmed.'" 2>&1)

    if echo "$TEST_RESULT" | grep -q "Setup confirmed\|working\|confirmed"; then
        print_success "Gemini API connection successful!"
    else
        print_warning "API test completed but response may indicate issues:"
        echo "$TEST_RESULT"
    fi
else
    print_warning "Skipping API test - no API key configured"
fi

# Create organized project structure
print_status "Creating project structure..."
mkdir -p log/gemini log/tmux projects configs roles project_specifications scripts
print_success "Project directories created"

# Enhanced configuration file
print_status "Creating sample configuration..."
cat > configs/orchestrator_config.json << 'EOF'
{
    "gemini_model": "gemini-2.0-flash",
    "default_temperature": 0.7,
    "default_max_tokens": 2048,
    "rate_limits": {
        "requests_per_minute": 15,
        "requests_per_day": 200
    },
    "orchestrator": {
        "check_interval_minutes": 60,
        "max_concurrent_agents": 3
    },
    "project_manager": {
        "check_interval_minutes": 30,
        "max_engineers": 2
    },
    "logging": {
        "level": "INFO",
        "gemini_log": "log/gemini/gemini_orchestrator.log",
        "tmux_log": "log/tmux/tmux_orchestrator.log"
    }
}
EOF
print_success "Configuration created"

# Final success message with clear next steps
cat << EOF

${GREEN}🎉 Enhanced setup complete!${NC}

${BLUE}📋 Next steps:${NC}
1. Review configs/orchestrator_config.json
2. Create project specification: project_specifications/my_project_spec.md
3. Initialize system: ./scripts/master_orchestrator.sh
4. Create project manager: ./scripts/create_project_manager.sh orchestrator-master ProjectName spec.md

${BLUE}📁 Directory structure created:${NC}
• project_specifications/  →  Project .md files
• scripts/                →  Operational scripts
• roles/                  →  Agent role definitions
• log/gemini/            →  Gemini API logs
• log/tmux/              →  Tmux orchestrator logs
• projects/              →  Generated project outputs

${YELLOW}⚠️ Important notes:${NC}
• Free tier: 200 requests/day limit
• Rate limiting: 15 requests/minute
• Logs: Check log/ folders for troubleshooting
• Virtual env: Remember to activate with 'source venv/bin/activate'

${GREEN}🚀 Ready to create autonomous AI development teams!${NC}

EOF
