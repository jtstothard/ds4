# 12 — Real gfx906 one-card compile and smoke test

**What to build:** Obtain temporary access to a single MI50/gfx906 (NovoServe trial or eBay purchase with resale plan), compile DS4 GLM for gfx906 with the shim branch from ticket 09, load the GLM-5.2 model, and run a short generation. The deliverable is the first real evidence of whether DS4 GLM-5.2 executes correctly on the actual target hardware.

**Blocked by:** 08 (compile proof), 09 (shim merge), 10 (wave64 runtime test)

**Status:** blocked

- [ ] MI50 hardware access obtained (provider, cost, terms documented)
- [ ] ROCm version with gfx906 code objects confirmed working (`rocminfo`, `hipconfig`)
- [ ] DS4 GLM compiled for gfx906 using the shim branch from ticket 09
- [ ] GLM-5.2 GGUF model downloaded and loaded
- [ ] Short prompt run to completion — output captured and assessed for correctness
- [ ] Performance recorded (tokens/second prefill and decode)
- [ ] Written finding: gfx906 execution verdict, performance baseline, and whether the six-card purchase case advances or dies
