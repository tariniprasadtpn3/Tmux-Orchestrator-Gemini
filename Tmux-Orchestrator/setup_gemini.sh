#!/bin/bash
# Enhanced setup script for Gemini Tmux Orchestrator

echo "Setting up Enhanced Tmux-Orchestrator for Gemini..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# Check dependencies
print_status "Checking dependencies..."

if ! command -v python3 &> /dev/null; then
    print_error "python3 not found. Please install Python 3.9+."
    exit 1
fi

PYTHON_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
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

# Create virtual environment (optional but recommended)
print_status "Setting up Python environment..."
if [ ! -d "venv" ]; then
    python3 -m venv venv
    print_success "Virtual environment created"
fi

# Activate virtual environment
source venv/bin/activate 2>/dev/null || {
    print_warning "Could not activate virtual environment, using system Python"
}

# Install Python dependencies
print_status "Installing Python dependencies..."
pip3 install requests > /dev/null 2>&1
if [ $? -eq 0 ]; then
    print_success "Python dependencies installed"
else
    print_error "Failed to install Python dependencies"
    exit 1
fi

# Make scripts executable
print_status "Setting up script permissions..."
chmod +x *.sh 2>/dev/null
chmod +x *.py 2>/dev/null
print_success "Script permissions set"

# Check for API key
print_status "Checking API configuration..."
if [ -z "$GEMINI_API_KEY" ]; then
    print_warning "GEMINI_API_KEY not set."
    echo ""
    echo -e "${YELLOW}To get your free Gemini API key:${NC}"
    echo "1. Go to: https://aistudio.google.com"
    echo "2. Click 'Get API Key'"
    echo "3. Create a new API key"
    echo "4. Run: export GEMINI_API_KEY='your_key_here'"
    echo "5. Add it to your ~/.bashrc or ~/.zshrc for persistence"
    echo ""
    read -p "Do you want to set the API key now? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        read -s -p "Enter your Gemini API key: " API_KEY
        echo
        export GEMINI_API_KEY="$API_KEY"
        echo "export GEMINI_API_KEY='$API_KEY'" >> ~/.bashrc
        print_success "API key set and added to ~/.bashrc"
    fi
else
    print_success "GEMINI_API_KEY is configured"
fi

# Test the setup
print_status "Testing Gemini connection..."
if [ -n "$GEMINI_API_KEY" ]; then
    TEST_RESULT=$(python3 llm_interface_v2.py "Hello! Please confirm the enhanced setup is working. Just respond with 'Setup confirmed.'" 2>&1)

    if echo "$TEST_RESULT" | grep -q "Setup confirmed\|working\|confirmed"; then
        print_success "Gemini API connection successful!"
    else
        print_warning "API test completed but response may indicate issues:"
        echo "$TEST_RESULT"
    fi
else
    print_warning "Skipping API test - no API key configured"
fi

# Create initial project structure
print_status "Creating project structure..."
mkdir -p logs projects configs
print_success "Project directories created"

# Create sample configuration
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
    }
}
EOF
print_success "Sample configuration created"

echo ""
print_success "Enhanced setup complete!"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Review configs/orchestrator_config.json"
echo "2. Create your first project specification"
echo "3. Start tmux session: tmux new-session -s orchestrator"
echo "4. Run: python3 llm_interface_v2.py 'Start orchestrator mode'"
echo ""
echo -e "${YELLOW}Important notes:${NC}"
echo "• Free tier allows 200 requests per day"
echo "• Enhanced version includes rate limiting and logging"
echo "• Check tmux_orchestrator.log for detailed logs"
echo "• Use send_gemini_message_v2.sh for agent communication"
