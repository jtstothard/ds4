# Wayfinder: DS4 GLM-5.2 on 4–6× MI50

## Destination

Reach an evidence-backed purchase decision for a 4–6× MI50 gfx906 server intended to run DS4/DwarfStar GLM-5.2. Purchase only if evidence supports at least 90% confidence that the target workload will work usefully. If that threshold cannot be reached, identify a credible fallback workload and hardware-use/resale plan before any purchase.

## Notes

- This is a planning map, not an implementation ticket set.
- Primary skills: wayfinder, DS4 operations, ROCm/gfx906, systematic debugging, benchmark design, specialist-output auditing.
- Human gate: no hardware purchase, irreversible spend, or major port commitment without Jay's explicit approval.
- Procurement policy: buying the complete six-card system in bulk is acceptable; buying fewer cards first is not mandatory. However, the software compile/port gate must pass first, and the bulk purchase must have a meaningful acceptance/return window or strong individual-card resale value.
- Current decisive fact: DS4 gfx906 PR #574 supports DeepSeek-V4 infrastructure but contains no GLM-5.2 implementation; current main contains GLM ROCm code targeted at gfx1151.
- Existing evidence is not sufficient to claim DS4 GLM-5.2 on gfx906.

## Decisions so far

- [Target and confidence gate](tickets/01-target-and-confidence.md) — success means a 90%-confidence purchase decision plus a credible fallback if DS4 GLM cannot be justified.
- [Current code-base boundary](tickets/02-code-base-boundary.md) — PR #574 has gfx906/DeepSeek support but no GLM; main has GLM ROCm support but no gfx906 path.
- [GFX906 GLM port scope](tickets/03-gfx906-glm-port-scope.md) — current DS4 GLM-on-gfx906 is an open-ended port/rewrite for purchase purposes; only compile/scalar feasibility is presently bounded.

## Not yet specified

- Which GLM quantisation has a viable gfx906 memory and kernel path.
- Whether single-card GLM execution can be made correct on MI50.
- Whether distributed GLM layer routing works beyond Strix Halo.
- Whether six-card power, cooling, and PCIe topology are operationally acceptable.
- Whether a fallback workload is valuable enough to justify the hardware if DS4 GLM fails.

## Open decision tickets

### Execution tickets (staged confidence ladder)
The port-scope ticket (03) resolved as open-ended. These tickets form the staged evidence ladder — each gates the next, cheapest-first:

- [Compile-only gfx906 proof](tickets/08-compile-only-gfx906-proof.md) — free, no GPU. Can current GLM code compile for gfx906?
- [Apply PR #574 shim and re-compile](tickets/09-gfx906-shim-merge-attempt.md) — blocked by 08. Does the gfx906 WMMA shim cover GLM's hot paths?
- [MI300X wave64 runtime test](tickets/10-mi300x-wave64-runtime-test.md) — parallel start. Does GLM's wave32 code run correctly on wave64 hardware? Cheapest runtime test.
- [CPU/reference differential tests](tickets/11-cpu-reference-differential-tests.md) — parallel start. Algorithmic correctness of GLM kernels independent of GPU.
- [Real gfx906 one-card test](tickets/12-real-gfx906-hardware-test.md) — blocked by 08, 09, 10. First real MI50 execution.
- [Two-card distributed GLM test](tickets/13-two-card-distributed-glm-test.md) — blocked by 12. Distributed layer routing viability.
- [Final purchase decision](tickets/14-purchase-decision.md) — blocked by 10, 11, 12, 13. Go/no-go at 90% confidence.

### Pre-execution tickets (parallel, de-risk the MI300X test)

- [Publish t10 branch](tickets/15-publish-t10-branch.md) — push experimental branch + scripts to GitHub. No blockers.
- [Audit remaining wave64 paths](tickets/16-audit-wave64-paths.md) — find GLM-specific wave32 intrinsics before runtime test. No blockers.
- [CPU dry run](tickets/17-cpu-dry-run-vm.md) — validate scripts on disposable VM before spending cloud GPU budget. Blocked by 15.

### Earlier open tickets (may be superseded by execution tickets)

- [Single-card GLM proof](tickets/04-single-card-glm-proof.md) — superseded by 12.
- [Distributed GLM viability](tickets/05-distributed-glm-viability.md) — superseded by 13.
- [Fallback workload and residual value](tickets/06-fallback-workload.md) — feeds into 14 if purchase is declined.
- [Six-card purchase gate](tickets/07-purchase-gate.md) — superseded by 14.

## Out of scope

- Buying hardware during wayfinding.
- Treating ordinary GLM-5.2 llama.cpp/vLLM results as DS4 compatibility evidence.
- Treating DS4 DeepSeek-V4 gfx906 results as GLM compatibility evidence.
- Building a production service before the purchase decision is reached.
