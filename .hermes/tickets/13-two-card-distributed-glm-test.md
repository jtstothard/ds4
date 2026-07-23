# 13 — Two-card distributed GLM test on gfx906

**What to build:** Run DS4 GLM-5.2 in distributed layer-routing mode across two MI50/gfx906 GPUs on the same host, validating that worker/coordinator layer slicing, KV allocation, SSD expert streaming, and router consistency all work at multi-GPU scale. The deliverable is the first evidence of whether the distributed topology you'd actually purchase (4-6 cards) is viable.

**Blocked by:** 12 (real gfx906 one-card test)

**Status:** blocked

- [ ] Two MI50 GPUs on one host, both visible to ROCm (`rocminfo` shows two gfx906 devices)
- [ ] DS4 distributed mode launched (worker + coordinator)
- [ ] Non-zero worker layer ranges confirmed
- [ ] GLM model loaded across both cards
- [ ] Short prompt run to completion — output captured and assessed for correctness
- [ ] Distributed-specific checks: local KV allocation, selected-address expert cache, cache size below full-layer size, layer transitions
- [ ] Performance recorded (tokens/second, inter-GPU communication overhead)
- [ ] Written finding: distributed viability verdict and whether six-card scale-up is credible
