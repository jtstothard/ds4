# 10 — MI300X wave64 runtime test

**What to build:** Rent an MI300X instance (gfx942, native wave64) on cloud, compile DS4 GLM for gfx942, load a GLM model, and run a short generation. The deliverable is a correctness verdict: does GLM's hardcoded wave32 shuffle/reduction code produce correct output on wave64 hardware? If GLM produces garbage here, it will fail on gfx906 too — killing the purchase case. If it produces correct output, the highest-risk runtime unknown is resolved.

**Blocked by:** None — can start immediately (parallel with 08/09).

**Status:** ready-for-agent

- [ ] MI300X instance rented (Vultr / RunPod / AMD Developer Cloud) with root access and ROCm
- [ ] DS4 compiled for gfx942 (`make strix-halo ROCM_ARCH=gfx942` or equivalent)
- [ ] GLM-5.2 model downloaded or a subset loaded
- [ ] Short prompt run to completion — output captured
- [ ] Output correctness assessed (coherent text vs garbage/corruption)
- [ ] Written finding: wave64 compatibility verdict, exact output sample, and whether gfx906 runtime risk is reduced or confirmed
