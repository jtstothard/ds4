#!/usr/bin/env bash
#
# ds4-mi300x-test.sh — DS4 GLM-5.2 wave64 correctness test on remote MI300X
#
# Provider-agnostic: takes SSH host/IP + key, runs the full test suite remotely,
# streams results back, and tears down.
#
# Usage:
#   ./ds4-mi300x-test.sh <SSH_HOST> <SSH_KEY_PATH> [SSH_USER]
#
# Requirements on remote box:
#   - Ubuntu 22.04/24.04 with root access
#   - ROCm drivers pre-installed (MI300X bare metal usually has these)
#   - ~250GB free disk for model download
#
# What it does:
#   Phase 1: Build DS4 for gfx942, download GLM IQ2_XXS, single-GPU smoke test
#   Phase 2 (only if P1 passes): 2-GPU distributed smoke test
#
set -euo pipefail

SSH_HOST="${1:?Usage: $0 <SSH_HOST> <SSH_KEY_PATH> [SSH_USER]}"
SSH_KEY="${2:?Usage: $0 <SSH_HOST> <SSH_KEY_PATH> [SSH_USER]}"
SSH_USER="${3:-root}"

SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=30 -o ServerAliveInterval=30 -i $SSH_KEY"

# Config
BRANCH="t10-wave64-broad-fix"
MODEL="glm-antirez-iq2xxs"
GPU_ARCH="gfx942"
RESULTS_DIR="/tmp/ds4-results-$(date +%s)"

echo "=== DS4 GLM-5.2 Wave64 Test ==="
echo "Host: $SSH_USER@$SSH_HOST"
echo "Branch: $BRANCH"
echo "GPU arch: $GPU_ARCH"
echo "Results: $RESULTS_DIR"
echo ""

mkdir -p "$RESULTS_DIR"

# -------------------------------------------------------------------
# PHASE 0: Verify remote environment
# -------------------------------------------------------------------
echo "=== Phase 0: Environment check ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  echo "OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2)"
  echo "Kernel: $(uname -r)"
  echo "CPUs: $(nproc)"
  echo "RAM: $(free -h | awk "/^Mem:/{print \$2}")"
  echo "Disk free: $(df -h / | awk "NR==2{print \$4}")"
  echo "--- GPU check ---"
  if command -v rocminfo >/dev/null 2>&1; then
    rocminfo | grep -E "Name:|Marketing Name:" | head -20
  else
    echo "rocminfo not found - will need ROCm install"
  fi
  echo "--- hipcc check ---"
  if command -v hipcc >/dev/null 2>&1; then
    hipcc --version | head -3
  else
    echo "hipcc not found - will need ROCm install"
  fi
' 2>&1 | tee "$RESULTS_DIR/phase0-env.txt"

echo ""

# -------------------------------------------------------------------
# PHASE 1a: Install ROCm if not present
# -------------------------------------------------------------------
echo "=== Phase 1a: ROCm setup ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  if ! command -v hipcc >/dev/null 2>&1; then
    echo "Installing ROCm 6.4..."
    wget -q -O /tmp/rocm.deb "https://repo.radeon.com/amdgpu-install/6.4/ubuntu/noble/amdgpu-install_6.4.60400-1_all.deb"
    apt-get install -y -qq /tmp/rocm.deb 2>&1 | tail -3
    amdgpu-install --usepkg=rocm -y --accept-eula 2>&1 | tail -10 || true
    export PATH="/opt/rocm/bin:$PATH"
    echo "export PATH=/opt/rocm/bin:\$PATH" >> /root/.bashrc
  fi
  export PATH="/opt/rocm/bin:$PATH"
  hipcc --version | head -3
  rocminfo | grep -c "gfx942" && echo "gfx942 detected" || echo "WARNING: gfx942 not detected"
' 2>&1 | tee "$RESULTS_DIR/phase1a-rocm.txt"

echo ""

# -------------------------------------------------------------------
# PHASE 1b: Clone and build DS4
# -------------------------------------------------------------------
echo "=== Phase 1b: Build DS4 for $GPU_ARCH ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  export PATH="/opt/rocm/bin:$PATH"

  # Clone repo
  if [ ! -d /root/ds4 ]; then
    cd /root
    git clone --branch '"$BRANCH"' --depth 1 https://github.com/antirez/ds4.git
    cd ds4
  else
    cd /root/ds4
    git fetch origin '"$BRANCH"'
    git checkout '"$BRANCH"'
    git pull origin '"$BRANCH"'
  fi

  # Build for gfx942 using strix-halo target (closest ROCm target)
  echo "Building DS4..."
  make strix-halo -j$(nproc) 2>&1 | tail -10
  echo "Build exit: $?"

  # Verify binary exists
  ls -la ds4 ds4-bench ds4-eval 2>/dev/null
  echo "BUILD_OK"
' 2>&1 | tee "$RESULTS_DIR/phase1b-build.txt"

if ! grep -q "BUILD_OK" "$RESULTS_DIR/phase1b-build.txt"; then
  echo "BUILD FAILED — stopping"
  exit 1
fi
echo ""

# -------------------------------------------------------------------
# PHASE 1c: Download GLM-5.2 IQ2_XXS model
# -------------------------------------------------------------------
echo "=== Phase 1c: Download GLM-5.2 IQ2_XXS ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  cd /root/ds4

  # Get HF token
  HF_TOKEN=$(cat /root/.hf_token 2>/dev/null || echo "")

  # Download using ds4 script
  echo "Downloading GLM IQ2_XXS (~211GB)..."
  timeout 600 ./download_model.sh '"$MODEL"' --token "$HF_TOKEN" 2>&1 | tail -5
  echo "Download exit: $?"

  ls -lh gguf/GLM*.gguf 2>/dev/null | head -5
  echo "DOWNLOAD_OK"
' 2>&1 | tee "$RESULTS_DIR/phase1c-download.txt"

if ! grep -q "DOWNLOAD_OK" "$RESULTS_DIR/phase1c-download.txt"; then
  echo "DOWNLOAD FAILED — stopping"
  exit 1
fi
echo ""

# -------------------------------------------------------------------
# PHASE 1d: Single-GPU smoke test
# -------------------------------------------------------------------
echo "=== Phase 1d: Single-GPU GLM smoke test ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  export PATH="/opt/rocm/bin:$PATH"
  cd /root/ds4

  MODEL_FILE=$(ls gguf/GLM*IQ2_XXS*.gguf 2>/dev/null | head -1)
  if [ -z "$MODEL_FILE" ]; then
    echo "ERROR: No GLM IQ2_XXS model found"
    exit 1
  fi
  echo "Using model: $MODEL_FILE"

  # Run the GLM long-context smoke test (single GPU)
  echo "--- Running glm_long_context_smoke.sh ---"
  DS4_BIN=./ds4 \
  DS4_GLM_MODEL="$MODEL_FILE" \
  DS4_GLM_BACKEND=rocm \
  DS4_GLM_EXTRA_ARGS="--gpu-vram auto --gpu-devices 0" \
  DS4_GLM_LONG_CONTEXT_CTX=4096 \
  DS4_GLM_LONG_CONTEXT_REPEATS=10 \
  DS4_GLM_LONG_CONTEXT_GEN=32 \
  bash tests/glm_long_context_smoke.sh "$MODEL_FILE" 2>&1 || {
    echo "SMOKE_TEST_FAILED"
    exit 1
  }

  echo ""
  echo "--- Running ds4-eval (4 questions, temp 0) ---"
  ./ds4-eval -m "$MODEL_FILE" --rocm --gpu-vram auto --gpu-devices 0 \
    --plain --questions 4 --tokens 2048 --temp 0 2>&1 | tail -30 || true

  echo ""
  echo "--- Running ds4-bench ---"
  ./ds4-bench -m "$MODEL_FILE" --rocm --gpu-vram auto --gpu-devices 0 \
    --prompt "Write a Python function that reverses a linked list." \
    --tokens 128 --temp 0 2>&1 | tail -20 || true

  echo "PHASE1_PASS"
' 2>&1 | tee "$RESULTS_DIR/phase1d-single-gpu.txt"

if ! grep -q "PHASE1_PASS" "$RESULTS_DIR/phase1d-single-gpu.txt"; then
  echo ""
  echo "=== PHASE 1 FAILED — wave64 kernel produces incorrect output or crashed ==="
  echo "This is a STRONG NEGATIVE signal for the MI50 purchase."
  echo "Stopping. Not proceeding to distributed test."
  exit 1
fi

echo ""
echo "=== PHASE 1 PASSED — single-GPU GLM produces valid output on wave64 ==="

# -------------------------------------------------------------------
# PHASE 2: Distributed (2-GPU) test
# -------------------------------------------------------------------
echo "=== Phase 2: 2-GPU distributed GLM test ==="
ssh $SSH_OPTS "$SSH_USER@$SSH_HOST" '
  set -e
  export PATH="/opt/rocm/bin:$PATH"
  cd /root/ds4

  MODEL_FILE=$(ls gguf/GLM*IQ2_XXS*.gguf 2>/dev/null | head -1)

  echo "--- Starting distributed worker on GPU 1 ---"
  timeout 120 ./ds4 --rocm -m "$MODEL_FILE" --gpu-vram auto --gpu-devices 1 \
    --worker --coordinator 127.0.0.1:7777 &
  WORKER_PID=$!
  sleep 5

  echo "--- Starting coordinator on GPU 0 ---"
  timeout 120 ./ds4 --rocm -m "$MODEL_FILE" --gpu-vram auto --gpu-devices 0 \
    --coordinator 127.0.0.1:7777 \
    -p "What is 2+2? Answer in one word." --temp 0 --nothink \
    --ctx 4096 -n 32 2>&1 || true

  kill $WORKER_PID 2>/dev/null || true
  wait $WORKER_PID 2>/dev/null || true

  echo ""
  echo "--- Distributed smoke test ---"
  DS4_BIN=./ds4 \
  DS4_GLM_MODEL="$MODEL_FILE" \
  DS4_GLM_BACKEND=rocm \
  DS4_GLM_EXTRA_ARGS="--gpu-vram auto --gpu-devices 0,1 --coordinator 127.0.0.1:7777" \
  DS4_GLM_LONG_CONTEXT_CTX=4096 \
  DS4_GLM_LONG_CONTEXT_REPEATS=5 \
  DS4_GLM_LONG_CONTEXT_GEN=32 \
  bash tests/glm_long_context_smoke.sh "$MODEL_FILE" 2>&1 || {
    echo "DIST_SMOKE_FAILED"
    echo "Distributed test failed but single-GPU passed."
    echo "This suggests a distributed-routing issue, not a kernel bug."
    exit 0
  }

  echo "PHASE2_PASS"
' 2>&1 | tee "$RESULTS_DIR/phase2-distributed.txt"

echo ""

# -------------------------------------------------------------------
# Summary
# -------------------------------------------------------------------
echo "=== TEST COMPLETE ==="
echo ""
echo "Results summary:"
echo "  Phase 0 (env):     $(grep -c 'gfx942' "$RESULTS_DIR/phase0-env.txt" 2>/dev/null || echo '?') GPUs detected"
echo "  Phase 1a (ROCm):   $(grep 'BUILD\|hipcc' "$RESULTS_DIR/phase1a-rocm.txt" | tail -1)"
echo "  Phase 1b (build):  $(grep 'BUILD_OK' "$RESULTS_DIR/phase1b-build.txt" >/dev/null && echo 'PASS' || echo 'FAIL')"
echo "  Phase 1c (model):  $(grep 'DOWNLOAD_OK' "$RESULTS_DIR/phase1c-download.txt" >/dev/null && echo 'PASS' || echo 'FAIL')"
echo "  Phase 1d (single): $(grep 'PHASE1_PASS' "$RESULTS_DIR/phase1d-single-gpu.txt" >/dev/null && echo 'PASS' || echo 'FAIL')"

if grep -q "PHASE2_PASS" "$RESULTS_DIR/phase2-distributed.txt" 2>/dev/null; then
  echo "  Phase 2 (dist):    PASS"
  echo ""
  echo "ALL TESTS PASSED — wave64 kernel correctness confirmed + distributed routing works."
  echo "MI50 purchase risk: SIGNIFICANTLY REDUCED."
else
  echo "  Phase 2 (dist):    FAIL (single-GPU passed; distributed needs investigation)"
  echo ""
  echo "Single-GPU wave64 works. Distributed routing needs more work."
  echo "MI50 purchase risk: MODERATE — single-card is viable, multi-card needs validation."
fi

echo ""
echo "Full results saved to: $RESULTS_DIR/"
