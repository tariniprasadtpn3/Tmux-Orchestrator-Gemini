#!/bin/bash
# Fixed: No project name for coordination messages

SOURCE_SESSION=$1
TARGET_SESSION=$2
MESSAGE=$3
PROJECT_CONTEXT=${4:-"general"}

if [ -z "$SOURCE_SESSION" ] || [ -z "$TARGET_SESSION" ] || [ -z "$MESSAGE" ]; then
    echo "Usage: $0 <source_session:window> <target_session:window> <message> [project_context]"
    exit 1
fi

ENHANCED_MESSAGE="[CROSS-SESSION] FROM: $SOURCE_SESSION TO: $TARGET_SESSION
[PROJECT: $PROJECT_CONTEXT] [TIME: $(date '+%H:%M:%S')]

$MESSAGE

[REPLY EXPECTED: Acknowledge receipt and provide status]"

# FIXED: Remove project name - coordination messages shouldn't create files
./send-gemini-message.sh "$TARGET_SESSION" "$ENHANCED_MESSAGE" 0.7 2048

echo "[$(date)] CROSS-SESSION: $SOURCE_SESSION -> $TARGET_SESSION: $MESSAGE" >> multi_agent_communication.log

echo "✅ Cross-session message sent"
