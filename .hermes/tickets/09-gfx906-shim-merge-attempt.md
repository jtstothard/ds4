# 09 — Apply PR #574 gfx906 shim and re-compile GLM

**What to build:** Merge PR #574's compatibility layer (`rocm/ds4_rocm_wmma_gfx906.cuh`, `DS4_GFX906` guards, wave64 handling, disabled WMMA paths) onto current main's GLM code in a throwaway branch, then re-compile for gfx906. The deliverable is a pass/fail report identifying whether the shim covers all GLM hot paths, or which GLM-specific kernels still fail.

**Blocked by:** 08 (Compile-only gfx906 proof)

**Status:** ready-for-agent

- [ ] Throwaway branch created from current main (`efdadd4`)
- [ ] PR #574's gfx906 shim, guards, and build target cherry-picked or manually applied
- [ ] `make gfx906 ROCM_ARCH=gfx906` compiles or fails with captured errors
- [ ] Every GLM-specific kernel path audited: router (`ds4_rocm_router.cuh`), attention (`ds4_rocm_glm.cuh`), MoE (`ds4_rocm_moe_launch.cuh`), Q8 (`ds4_rocm_q8.cuh`), SSD/streaming
- [ ] Written finding: list of GLM kernels that pass vs fail after shim application, with exact error messages
