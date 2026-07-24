# 16 — Audit remaining GLM ROCm wave64-sensitive code paths

**What to build:**
The current wave64 fix covers two specific areas: (1) the rocWMMA API shim (`ds4_rocm_wmma_gfx906.cuh`) and (2) the Q8 scalar WMMA fallback in `ds4_rocm_q8.cuh`. GLM-specific kernel code lives in `ds4_rocm_glm.cuh` and may contain additional wave32-specific intrinsics, shuffle operations, or assumptions that would break on wave64 (gfx906/gfx942).

This ticket is a read-only audit: identify any remaining wave32-sensitive code paths in the GLM ROCm kernel files, document them, and flag any that would need a scalar fallback before the MI300X runtime test. Do NOT fix issues found — just document them for a follow-up ticket.

Files to audit:
- `ds4_rocm_glm.cuh` — GLM attention decode, router top-k, MoE expert projection
- `ds4_rocm_moe.cuh` — MoE kernel paths
- Any other `.cuh` files under `rocm/` that contain `__builtin_amdgcn`, `__shfl`, `wavefront`, `w32`, `w64`, or WMMA calls

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] grep all `rocm/*.cuh` and `ds4_rocm*.h` for wave32-specific intrinsics (`__builtin_amdgcn_wmma`, `__shfl`, `wavefrontsize32`, `w32`)
- [ ] For each hit, document: file, line, what it does, whether it's on the GLM path
- [ ] Check whether the `make strix-halo` target compiles any GLM-specific files that clean main does not
- [ ] Identify which hits are already covered by the `#ifdef DS4_GFX906` guard and which are not
- [ ] Produce a findings document at `.hermes/tickets/16-audit-findings.md`
