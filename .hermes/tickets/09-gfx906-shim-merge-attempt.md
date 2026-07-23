# 09 — Apply PR #574 gfx906 shim and re-compile GLM

**What to build:** Merge PR #574's compatibility layer (`rocm/ds4_rocm_wmma_gfx906.cuh`, `DS4_GFX906` guards, wave64 handling, disabled WMMA paths) onto current main's GLM code in a throwaway branch, then re-compile for gfx906. The deliverable is a pass/fail report identifying whether the shim covers all GLM hot paths, or which GLM-specific kernels still fail.

**Blocked by:** 08 (Compile-only gfx906 proof)

**Status:** resolved — gfx906 compiles with shim + scalar Q8 fallback

- [x] Throwaway branch created: `t09-gfx906-shim-test` (off main `efdadd4`)
- [x] PR #574's gfx906 shim (`rocm/ds4_rocm_wmma_gfx906.cuh`) applied
- [x] `DS4_GFX906` guards added to `ds4_rocm.h`, `ds4_rocm_q8.cuh`, `ds4_rocm_moe.cuh`
- [x] Scalar/shuffle fallback written for 8 `__builtin_amdgcn_wmma_f32_16x16x16_f16_w32` calls in Q8 kernel
- [x] **gfx906 compiles to valid object code (5.4MB)** — verified independently
- [x] GLM kernel paths pass syntax compilation (attention, router, MoE, embedding, SSD all included via `ds4_rocm.cu`)
- [x] Finding: the shim + Q8 fallback resolves all gfx906 compilation blockers

**Pre-existing upstream note:** clean unmodified main also fails to compile for gfx942 (MI300X) because the same gfx11-native Q8 builtins require `wavefrontsize32`. This is unrelated to the shim work.

**Commit:** `t09-gfx906-shim-test` branch, 4 files changed (shim header + 3 guarded includes + Q8 fallback).
**Evidence:** `hipcc -O2 -DDS4_GFX906 --offload-arch=gfx906 -c` → EXIT 0, 5.4MB object file generated.
