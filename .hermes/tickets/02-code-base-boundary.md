# Current code-base boundary

## Question

What do the current DS4 gfx906 and GLM ROCm code paths actually contain?

## Resolution

PR #574 contains gfx906/ROCm compatibility and distributed DeepSeek-V4 support but no GLM implementation. Current main contains GLM ROCm code (`rocm/ds4_rocm_glm.cuh`) and GLM model support, but defaults to gfx1151 and has no gfx906 compatibility target. A DS4 GLM-on-gfx906 effort therefore requires an explicit port/merge and cannot be treated as a build-flag change.
