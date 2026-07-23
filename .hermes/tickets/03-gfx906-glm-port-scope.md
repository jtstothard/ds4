# GFX906 GLM port scope

## Question

Can PR #574's gfx906 compatibility/distributed work be reconciled with current main's GLM ROCm implementation as a bounded port, or does it require an open-ended rewrite?

## Resolution

For purchase-confidence purposes, this is an **open-ended port/rewrite**, not a bounded compatibility merge. Confidence in that scope classification is high (approximately 85–90%), but confidence that the resulting system will run useful DS4 GLM-5.2 is still below Jay's 90% purchase threshold.

PR #574 proves a substantial gfx906 port of the pre-existing DeepSeek ROCm path, including wave64 compatibility, a gfx906 WMMA shim, selected quantization paths, router/attention changes, SSD expert streaming, distributed KV slicing, and six-gfx906 validation. It contains no `rocm/ds4_rocm_glm.cuh` and no GLM validation. Current main's GLM path adds separate indexed-attention, router, MoE, quantization, SSD, and distributed execution surfaces. Current main also defaults to gfx1151, unconditionally includes rocWMMA, contains direct wave32 assumptions, and lacks gfx906-specific guards for GLM hot paths.

The feasible near-term boundary is a real-hardware compile-only and scalar-correctness milestone. It must first prove the current GLM translation unit can compile for `gfx906` with the PR compatibility layer, then test GLM router, indexed attention, quantized MoE, SSD expert loading, and distributed layer slicing against CPU or known-good gfx1151 references. Performance-capable full GLM execution remains unbounded until those tests narrow the scope.

Required evidence before reconsidering purchase: ROCm/gfx906 compile; complete GLM model load; deterministic one-token and batched MoE; indexed-attention decode; Q2/Q4/IQ2 paths; SSD cold/resident modes; two-card distributed execution; long-context allocation; numerical comparison; and repeated thermal/stability testing. No local proof exists because this host has neither ROCm nor an AMD GPU.

References: [PR #574](https://github.com/antirez/ds4/pull/574), current main commit `efdadd4`, `rocm/ds4_rocm_glm.cuh`, `rocm/ds4_rocm_moe_launch.cuh`, `rocm/ds4_rocm_router.cuh`, `rocm/ds4_rocm_q8.cuh`, and the worker audit at `/home/hermes/.hermes/cache/delegation/live/deleg_717310f7/task-0.log`.
