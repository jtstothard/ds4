# 17 — CPU-only dry run of test scripts on disposable Proxmox VM

**What to build:**
Before spending MI300X dollars, validate that the test scripts (`scripts/ds4-mi300x-test.sh`) run without script-level bugs, dependency issues, or flow errors. A CPU-only disposable VM/LXC on Proxmox can exercise the entire script flow — clone, build (CPU target), dry-run smoke test invocation, teardown — without a GPU.

This does NOT validate GPU runtime correctness. It validates that the scripts are syntactically correct, dependencies resolve, and the orchestration flow works end-to-end.

**Approach:**
- Provision a temporary LXC (e.g., CT 104 or a throwaway VM) on Proxmox with Ubuntu 24.04
- Clone DS4 from the published `t10-wave64-broad-fix` branch (requires ticket 15)
- Run the build with `make cpu` (CPU target, no ROCm needed)
- Run the CPU smoke test flow against a tiny model if possible, or verify the script flow up to the GPU step
- Record any script bugs, missing dependencies, or flow errors
- Fix the scripts as needed
- Destroy the temporary VM/LXC after the dry run

**Blocked by:** 15 — branch must be pushed before cloning on the test host

**Status:** blocked

- [ ] Temporary LXC or VM provisioned on Proxmox with sufficient disk (150GB+)
- [ ] DS4 cloned from published branch
- [ ] `make cpu` succeeds on the test host
- [ ] Test script flow runs without bash errors or missing-dependency failures
- [ ] Any script bugs fixed and re-tested
- [ ] Temporary VM/LXC destroyed after validation
