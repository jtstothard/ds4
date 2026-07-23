# 08 — Compile-only gfx906 proof

**What to build:** Compile current DS4 GLM ROCm code (`ds4_rocm.cu` + all `rocm/ds4_rocm_glm.cuh` includes) targeting `gfx906` inside a pinned ROCm dev container, with no GPU present. The deliverable is a pass/fail report: either the translation unit compiles cleanly, or the exact error classes are catalogued (rocWMMA static assertions, wave-size intrinsics, missing guards, ISA rejections).

**Blocked by:** None — can start immediately.

**Status:** resolved — blocked by upstream rocWMMA

- [x] ROCm 7.2.4 dev container pulled and version pinned
- [x] `hipcc --offload-arch=gfx906 -fsyntax-only ds4_rocm.cu` attempted after installing `hipblas-dev`, `hipcub-dev`, `rocwmma-dev`, and `rocblas-dev`
- [ ] Full object generation is not attempted because syntax compilation fails
- [x] Primary error captured: rocWMMA `config.hpp:79:15: error: static assertion failed: Unsupported architecture`
- [x] Finding: current main does **not** compile for gfx906 without a compatibility shim; the failure occurs during unconditional rocWMMA inclusion before GLM kernel-specific checks

**Evidence:** ROCm 7.2.4 / HIP 7.2.53211, command `hipcc -std=c++17 --offload-arch=gfx906 -I. -fsyntax-only ds4_rocm.cu`. This is a real compile failure, not a missing-package failure.
