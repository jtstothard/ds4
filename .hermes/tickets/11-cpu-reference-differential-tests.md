# 11 — CPU/reference differential tests for GLM kernels

**What to build:** Build DS4 CPU-only (`make cpu`) and run reference tests for GLM-specific algorithmic logic against known-good outputs. The deliverable is a set of passing/failing differential test results for GLM router top-k selection, indexed attention, Q8 activation quantization, MoE expert projection, and SSD layer planning — all independent of GPU execution.

**Blocked by:** None — can start immediately (parallel with 08/09/10).

**Status:** partially resolved — CPU baseline passes; GLM-specific differential fixtures are not present

- [x] `make cpu` succeeds: `ds4`, `ds4-server`, `ds4-bench`, `ds4-eval`, and `ds4-agent` built
- [x] CPU test binary passed: `ds4 tests: ok`
- [x] Agent tests passed: `ds4-agent tests: ok`
- [x] Extractor self-tests passed: `ds4-eval: answer extractor self-tests passed`
- [x] Layer-pack tests passed: `97/97 checks passed`
- [x] Engine multi-GPU placement tests passed: `98/98 checks passed`
- [x] GPU argument CLI tests passed: `PASS=44 FAIL=0`
- [ ] GLM router top-k, indexed attention, quantization, MoE, and SSD numerical differential fixtures are not exposed by the current CPU test suite
- [x] Finding: the CPU/build/placement baseline is healthy, but this does not yet validate GLM GPU numerics; dedicated GLM reference fixtures would be a separate follow-up

**Evidence:** all commands were run against current main in `/home/hermes/ds4`; the repository's `make test` target itself is not CPU-clean because it unconditionally invokes `/usr/local/cuda/bin/nvcc`, which is absent. The CPU-equivalent tests were built and run directly with `DDS4_NO_GPU`.
