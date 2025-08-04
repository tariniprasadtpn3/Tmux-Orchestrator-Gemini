#!/bin/bash
# Fixed: No project name for master orchestrator

TMUX_SESSION="orchestrator-master"
tmux new-session -d -s "$TMUX_SESSION" -n "master"
tmux send-keys -t "$TMUX_SESSION:master" "cd $(pwd)" C-m
tmux send-keys -t "$TMUX_SESSION:master" "export GEMINI_API_KEY=$GEMINI_API_KEY" C-m

# FIXED: Remove project name to avoid file creation
./send-gemini-message.sh "$TMUX_SESSION:master" "You are the MASTER ORCHESTRATOR managing the multi-session system.
1. Coordinate project managers across sessions.
2. Monitor system health.
3. Schedule system-wide check-ins.
4. Manage cross-session communication.

System start time: $(date)" 0.7 2048

sleep 3
echo "Orchestrator system session '$TMUX_SESSION' created with master window."
