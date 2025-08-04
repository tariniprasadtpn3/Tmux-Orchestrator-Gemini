#!/bin/bash
# Monitor multi-session orchestrator system

echo "Multi-Session Orchestrator System Status"
echo "=================================="

tmux list-sessions

echo ""
echo "Detailed session windows:"

for session in $(tmux list-sessions -F "#{session_name}"); do
    echo "Session: $session"
    tmux list-windows -t "$session" -F "  - #{window_index}: #{window_name}"
done

echo ""
echo "Recent communication logs:"
tail -10 multi_agent_communication.log 2>/dev/null || echo "No communication logs found"
