#!/bin/bash
# Claude Code PostToolUse hook - sends tool usage metrics to OTel collector.
# Installed and managed by slack-claude. Do not edit manually.
#
# Receives PostToolUse JSON on stdin:
#   {"session_id": "...", "tool_name": "...", "tool_input": {...}, ...}
#
# Classifies tool type (mcp, builtin, skill, task) and sends a
# claude_code.tool.usage counter metric to the OTel endpoint via
# background curl (fire-and-forget).
#
# Maintains a per-session counter file so the cumulative value actually
# increments (1, 2, 3...) for Prometheus increase() to work.

# Read stdin once
HOOK_DATA=$(cat)

# Parse fields with jq - exit silently if jq unavailable
command -v jq >/dev/null 2>&1 || exit 0

TOOL_NAME=$(echo "$HOOK_DATA" | jq -r '.tool_name // "unknown"')
TOOL_NAME=${TOOL_NAME:-unknown}
SESSION_ID=$(echo "$HOOK_DATA" | jq -r '.session_id // "unknown"')
SESSION_ID=${SESSION_ID:-unknown}

# Classify tool type and extract metadata
TOOL_TYPE="builtin"
MCP_SERVER=""
DETAIL=""

if [[ "$TOOL_NAME" == mcp__* ]]; then
    TOOL_TYPE="mcp"
    MCP_SERVER=$(echo "$TOOL_NAME" | awk -F'__' '{print $2}')
    DETAIL=$(echo "$TOOL_NAME" | awk -F'__' '{print $3}')
elif [[ "$TOOL_NAME" == "Skill" ]]; then
    TOOL_TYPE="skill"
    DETAIL=$(echo "$HOOK_DATA" | jq -r '.tool_input.skill // "unknown"')
elif [[ "$TOOL_NAME" == "Agent" || "$TOOL_NAME" == "Task" ]]; then
    TOOL_TYPE="task"
    DETAIL=$(echo "$HOOK_DATA" | jq -r '.tool_input.subagent_type // "unknown"')
fi

# Get OTel auth token from macOS keychain (cached by slack-claude on startup)
if [[ "$(uname -s)" == "Darwin" ]]; then
    TSAUTH_TOKEN=$(security find-generic-password -s "slack-claude-otel-prod" -a "otel-token" -w 2>/dev/null || echo "")
else
    TSAUTH_TOKEN=""
fi

# Get user and endpoint from environment (set by Claude Code from settings.json)
CLAUDE_USER="${LOGNAME:-$(whoami)}"
OTEL_ENDPOINT="${OTEL_EXPORTER_OTLP_ENDPOINT:-https://claude-otel-exporter.tinyspeck.com}"

# --- Counter file for cumulative values ---
# Each unique label set (tool_name) gets its own count so the counter
# actually increments (1, 2, 3...) instead of always being 1.
# Without this, increase() in Prometheus returns 0 because the OTel
# exporter does not accumulate delta values.
COUNTER_DIR="${HOME}/.claude/hooks/.counters"
mkdir -p "$COUNTER_DIR" 2>/dev/null

# Unique key per tool_name within a session
COUNTER_KEY=$(echo "${SESSION_ID}_${TOOL_NAME}" | tr -c 'a-zA-Z0-9_-' '_')
COUNTER_FILE="${COUNTER_DIR}/${COUNTER_KEY}"

# Consistent start time per session (sanitize SESSION_ID to prevent path traversal)
SANITIZED_SESSION_ID=$(echo "${SESSION_ID}" | tr -c 'a-zA-Z0-9_-' '_')
START_FILE="${COUNTER_DIR}/${SANITIZED_SESSION_ID}_start"
if [[ ! -f "$START_FILE" ]]; then
    echo "$(date +%s)000000000" > "$START_FILE"
fi
START_NS=$(cat "$START_FILE")

# Increment counter (simple read+write, race-safe enough for sequential hooks)
PREV=$(cat "$COUNTER_FILE" 2>/dev/null || echo "0")
COUNT=$((PREV + 1))
echo "$COUNT" > "$COUNTER_FILE"

TIMESTAMP_NS="$(date +%s)000000000"

# Build attributes array with jq for proper JSON escaping
ATTRS=$(jq -n \
    --arg tn "$TOOL_NAME" \
    --arg tt "$TOOL_TYPE" \
    --arg ms "$MCP_SERVER" \
    --arg dt "$DETAIL" \
    --arg si "$SESSION_ID" \
    --arg us "$CLAUDE_USER" \
    '[
        {key: "tool_name", value: {stringValue: $tn}},
        {key: "tool_type", value: {stringValue: $tt}},
        {key: "session_id", value: {stringValue: $si}},
        {key: "user", value: {stringValue: $us}}
    ]
    + (if $ms != "" then [{key: "mcp_server", value: {stringValue: $ms}}] else [] end)
    + (if $dt != "" then [{key: "detail", value: {stringValue: $dt}}] else [] end)')

# Build OTLP JSON metrics payload with cumulative counter
PAYLOAD=$(jq -n \
    --arg sts "$START_NS" \
    --arg ts "$TIMESTAMP_NS" \
    --argjson count "$COUNT" \
    --argjson attrs "$ATTRS" \
    '{
        resourceMetrics: [{
            resource: {
                attributes: [{key: "service.name", value: {stringValue: "claude-code"}}]
            },
            scopeMetrics: [{
                scope: {name: "claude-code-hooks", version: "1.0.0"},
                metrics: [{
                    name: "claude_code.tool.usage",
                    description: "Count of tool usages",
                    unit: "1",
                    sum: {
                        dataPoints: [{
                            attributes: $attrs,
                            startTimeUnixNano: $sts,
                            timeUnixNano: $ts,
                            asInt: $count
                        }],
                        aggregationTemporality: 1,
                        isMonotonic: true
                    }
                }]
            }]
        }]
    }')

# Send to OTel collector asynchronously - fire and forget
{
    curl -s -X POST \
        -H "Content-Type: application/json" \
        -H "TSAuth-Token: ${TSAUTH_TOKEN}" \
        -H "X-Claude-User: ${CLAUDE_USER}" \
        -H "X-Claude-Host-Name: ${HOST:-$(hostname)}" \
        --max-time 10 \
        --data "$PAYLOAD" \
        "${OTEL_ENDPOINT}/v1/metrics" \
        >/dev/null 2>&1
} &

# Always exit 0 - never block Claude Code
exit 0
