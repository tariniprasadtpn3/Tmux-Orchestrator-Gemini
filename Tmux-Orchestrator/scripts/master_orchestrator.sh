#!/bin/bash
# Fixed master_orchestrator.sh with correct path to send-gemini-message.sh

TMUX_SESSION="orchestrator-master"

# Check if session already exists
if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
    echo "✅ Session '$TMUX_SESSION' already exists. Attaching..."
    tmux attach -t "$TMUX_SESSION"
    exit 0
fi

echo "🚀 Creating new orchestrator session..."

# Create new detached session
tmux new-session -d -s "$TMUX_SESSION" -n "master"
tmux send-keys -t "$TMUX_SESSION:master" "cd $(pwd)" C-m
tmux send-keys -t "$TMUX_SESSION:master" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

# FIXED: Use ./send-gemini-message.sh instead of ../send-gemini-message.sh
../send-gemini-message.sh "$TMUX_SESSION:master" "You are the MASTER ORCHESTRATOR managing the multi-session system.
1. Coordinate project managers across sessions.
2. Monitor system health.
3. Schedule system-wide check-ins.
4. Manage cross-session communication.

System start time: $(date)" 0.7 2048

sleep 3

cat << EOF

✅ Orchestrator system session '$TMUX_SESSION' created successfully!

📋 To monitor your agents:
  tmux attach -t $TMUX_SESSION

🎛️ Inside tmux, navigate with:
  Ctrl+B, then 0  →  Master Orchestrator
  Ctrl+B, then 1  →  Project Manager windows
  Ctrl+B, then 2  →  Engineer windows

🔧 Next steps:
  ./scripts/create_project_manager.sh $TMUX_SESSION ProjectName spec_file.md

EOF
