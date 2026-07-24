#!/usr/bin/env bash
#
# ds4-vultr-budget-watchdog.sh — Hard deadline auto-destroy for Vultr bare metal
#
# Runs from the Hermes host (NOT the test box). Polls the Vultr API and
# destroys the instance unconditionally at the deadline, regardless of
# whether the test script is still running.
#
# Usage:
#   ./ds4-vultr-budget-watchdog.sh <INSTANCE_ID> <MAX_MINUTES> [VULTR_API_KEY]
#
# The watchdog also checks every 60s and destroys if:
#   - Instance is powered off / stopped
#   - Instance status becomes "errored"
#
set -euo pipefail

INSTANCE_ID="${1:?Usage: $0 <INSTANCE_ID> <MAX_MINUTES> [VULTR_API_KEY]}"
MAX_MINUTES="${2:?Usage: $0 <INSTANCE_ID> <MAX_MINUTES> [VULTR_API_KEY]}"
VULTR_KEY="${3:-$(op item get 'www.vultr.com' --vault 'Homelab' --field 'api key' --reveal 2>/dev/null)}"

DEADLINE=$(( $(date +%s) + MAX_MINUTES * 60 ))
START_TIME=$(date +%s)

echo "=== Vultr Budget Watchdog ==="
echo "Instance: $INSTANCE_ID"
echo "Max runtime: $MAX_MINUTES minutes ($(( MAX_MINUTES * 60 ))s)"
echo "Hard deadline: $(date -d "@$DEADLINE" '+%H:%M:%S' 2>/dev/null || date -r $DEADLINE '+%H:%M:%S')"
echo "Auto-destroy conditions: deadline reached, instance stopped, or instance errored"
echo ""

destroy_instance() {
  local reason="$1"
  echo ""
  echo "=== DESTROYING INSTANCE: $reason ==="
  echo "Instance: $INSTANCE_ID"
  echo "Runtime: $(( ($(date +%s) - START_TIME) / 60 )) minutes"

  local resp
  resp=$(curl -4 -s --max-time 15 -X DELETE \
    "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
    -H "Authorization: Bearer $VULTR_KEY" 2>&1) || true

  if [ -z "$resp" ]; then
    echo "Destroy request sent (HTTP 204 = success)"
  else
    echo "Destroy response: $resp"
  fi

  # Verify destruction
  sleep 5
  local check
  check=$(curl -4 -s --max-time 10 \
    "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
    -H "Authorization: Bearer $VULTR_KEY" 2>/dev/null) || true

  if echo "$check" | grep -q "power_status"; then
    echo "WARNING: Instance may still exist. Manual check recommended."
  else
    echo "Instance destroyed successfully."
  fi

  echo "=== Watchdog complete ==="
  exit 0
}

while true; do
  NOW=$(date +%s)
  ELAPSED=$(( (NOW - START_TIME) / 60 ))
  REMAINING=$(( (DEADLINE - NOW) / 60 ))

  # Check deadline
  if [ "$NOW" -ge "$DEADLINE" ]; then
    destroy_instance "TIME LIMIT REACHED (${ELAPSED}m of ${MAX_MINUTES}m)"
  fi

  # Poll instance status
  STATUS=$(curl -4 -s --max-time 10 \
    "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
    -H "Authorization: Bearer $VULTR_KEY" 2>/dev/null) || true

  if [ -n "$STATUS" ]; then
    POWER=$(echo "$STATUS" | python3 -c "import sys,json; d=json.load(sys.stdin).get('bare_metal',{}); print(d.get('power_status','unknown'))" 2>/dev/null || echo "unknown")
    STATE=$(echo "$STATUS" | python3 -c "import sys,json; d=json.load(sys.stdin).get('bare_metal',{}); print(d.get('server_status','unknown'))" 2>/dev/null || echo "unknown")

    # Check for stopped instance
    if [ "$POWER" = "stopped" ] || [ "$POWER" = "off" ]; then
      echo "[$(date '+%H:%M:%S')] Instance is STOPPED — destroying to prevent idle billing"
      destroy_instance "Instance powered off/stopped at ${ELAPSED}m"
    fi

    # Check for errored state
    if echo "$STATE" | grep -qi "error\|failed"; then
      echo "[$(date '+%H:%M:%S')] Instance in ERROR state — destroying"
      destroy_instance "Instance errored at ${ELAPSED}m"
    fi

    echo "[$(date '+%H:%M:%S')] Running | ${ELAPSED}m elapsed, ${REMAINING}m remaining | power=$POWER status=$STATE"
  else
    echo "[$(date '+%H:%M:%S')] API unreachable, ${ELAPSED}m elapsed, ${REMAINING}m remaining (will retry)"
  fi

  sleep 60
done
