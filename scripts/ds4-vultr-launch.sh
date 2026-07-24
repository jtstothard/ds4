#!/usr/bin/env bash
#
# ds4-vultr-launch.sh — Provision Vultr MI300X, run test, auto-destroy
#
# This is the one-command entry point. It:
#   1. Provisions a preemptible 8x MI300X bare metal box
#   2. Starts the budget watchdog in the background
#   3. Waits for SSH to be ready
#   4. Runs ds4-mi300x-test.sh against the box
#   5. Destroys the instance when done (or watchdog kills it at deadline)
#
# Usage:
#   ./ds4-vultr-launch.sh [REGION] [MAX_MINUTES]
#
# Defaults: region=ewr, max_minutes=120
#
# Requirements:
#   - Vultr API key in 1Password (www.vultr.com)
#   - Vultr SSH key ID 5064fa69 (already uploaded)
#   - Vultr SSH private key in 1Password (Vultr item)
#
set -euo pipefail

REGION="${1:-ewr}"
MAX_MINUTES="${2:-120}"
SSH_KEY_ID="5064fa69-f36a-46b1-af84-0b8d0f224ed3"
PLAN="vbm-256c-2048gb-8-mi300x-gpu"
OS_ID="2284"  # Ubuntu 24.04

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== DS4 Vultr MI300X Launch ==="
echo "Region: $REGION"
echo "Plan: $PLAN (8x MI300X, preemptible)"
echo "Budget: $MAX_MINUTES minutes (\$$(python3 -c "print(round(14.80 * $MAX_MINUTES / 60, 2))")) max)"
echo ""

# Get credentials
VULTR_KEY=$(op item get 'www.vultr.com' --vault 'Homelab' --field 'api key' --reveal 2>/dev/null)
SSH_PRIVATE_KEY="/tmp/vultr-ds4-key-$$"

echo "Fetching SSH key from 1Password..."
op item get 'Vultr' --vault 'Homelab' --field 'private key' --reveal 2>/dev/null | \
  python3 -c "import sys; v=sys.stdin.read().strip(); print(v[1:] if v.startswith('\"') else v)" > "$SSH_PRIVATE_KEY"
chmod 600 "$SSH_PRIVATE_KEY"

# -------------------------------------------------------------------
# Step 1: Provision instance
# -------------------------------------------------------------------
echo "=== Provisioning MI300X instance in $REGION ==="

CREATE_RESP=$(curl -4 -s --max-time 30 -X POST "https://api.vultr.com/v2/bare-metals" \
  -H "Authorization: Bearer $VULTR_KEY" \
  -H "Content-Type: application/json" \
  -d "{
    \"region\": \"$REGION\",
    \"plan\": \"$PLAN\",
    \"os_id\": $OS_ID,
    \"label\": \"ds4-gfx942-test\",
    \"hostname\": \"mi300x-test\",
    \"ssh_key_ids\": [\"$SSH_KEY_ID\"],
    \"preemptible\": true
  }" 2>&1)

if echo "$CREATE_RESP" | grep -q "error"; then
  echo "PROVISION FAILED:"
  echo "$CREATE_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('error','unknown'))" 2>/dev/null || echo "$CREATE_RESP"
  echo ""
  echo "MI300X may be out of stock. Try a different region or wait for availability."
  rm -f "$SSH_PRIVATE_KEY"
  exit 1
fi

INSTANCE_ID=$(echo "$CREATE_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin).get('bare_metal',{}).get('id',''))" 2>/dev/null)

if [ -z "$INSTANCE_ID" ]; then
  echo "ERROR: Could not get instance ID from response"
  echo "$CREATE_RESP"
  rm -f "$SSH_PRIVATE_KEY"
  exit 1
fi

echo "Instance ID: $INSTANCE_ID"
echo ""

# -------------------------------------------------------------------
# Step 2: Start budget watchdog
# -------------------------------------------------------------------
echo "=== Starting budget watchdog ($MAX_MINUTES min hard cap) ==="
bash "$SCRIPT_DIR/ds4-vultr-budget-watchdog.sh" "$INSTANCE_ID" "$MAX_MINUTES" "$VULTR_KEY" &
WATCHDOG_PID=$!
echo "Watchdog PID: $WATCHDOG_PID"
echo ""

# -------------------------------------------------------------------
# Step 3: Wait for instance to be ready (get IP + SSH)
# -------------------------------------------------------------------
echo "=== Waiting for instance to provision ==="
INST_IP=""
for i in $(seq 1 30); do
  sleep 30
  INST_INFO=$(curl -4 -s --max-time 10 \
    "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
    -H "Authorization: Bearer $VULTR_KEY" 2>/dev/null) || true

  INST_IP=$(echo "$INST_INFO" | python3 -c "import sys,json; print(json.load(sys.stdin).get('bare_metal',{}).get('main_ip',''))" 2>/dev/null || echo "")
  STATUS=$(echo "$INST_INFO" | python3 -c "import sys,json; print(json.load(sys.stdin).get('bare_metal',{}).get('status',''))" 2>/dev/null || echo "")

  echo "  [$i/30] status=$STATUS ip=$INST_IP"

  if [ "$INST_IP" != "0.0.0.0" ] && [ -n "$INST_IP" ]; then
    # Try SSH
    if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
         -o ConnectTimeout=10 -o ServerAliveInterval=30 \
         -i "$SSH_PRIVATE_KEY" \
         "root@$INST_IP" "echo SSH_READY" 2>/dev/null | grep -q "SSH_READY"; then
      echo "SSH connected!"
      break
    fi
  fi
done

if [ -z "$INST_IP" ] || [ "$INST_IP" = "0.0.0.0" ]; then
  echo "ERROR: Instance did not get an IP within 15 minutes"
  echo "Destroying instance and exiting..."
  curl -4 -s -X DELETE "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
    -H "Authorization: Bearer $VULTR_KEY" 2>/dev/null || true
  kill $WATCHDOG_PID 2>/dev/null || true
  rm -f "$SSH_PRIVATE_KEY"
  exit 1
fi

echo ""
echo "Instance ready: $INST_IP"
echo ""

# -------------------------------------------------------------------
# Step 4: Run the test suite
# -------------------------------------------------------------------
echo "=== Running DS4 test suite ==="
bash "$SCRIPT_DIR/ds4-mi300x-test.sh" "$INST_IP" "$SSH_PRIVATE_KEY" "root" || true

# -------------------------------------------------------------------
# Step 5: Cleanup
# -------------------------------------------------------------------
echo ""
echo "=== Cleaning up ==="
echo "Destroying instance $INSTANCE_ID..."
curl -4 -s -X DELETE "https://api.vultr.com/v2/bare-metals/$INSTANCE_ID" \
  -H "Authorization: Bearer $VULTR_KEY" 2>/dev/null || true

# Kill watchdog
kill $WATCHDOG_PID 2>/dev/null || true
wait $WATCHDOG_PID 2>/dev/null || true

rm -f "$SSH_PRIVATE_KEY"
echo "Done. Instance destroyed, keys cleaned."
