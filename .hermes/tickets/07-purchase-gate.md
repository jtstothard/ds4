# Six-card purchase gate

## Question

What measured evidence is sufficient to claim at least 90% confidence in a six-MI50 DS4 GLM-5.2 purchase, and may the complete system be bought in bulk rather than staged card-by-card?

## Decision

Bulk purchase is acceptable and a one/two-card purchase is not mandatory, because the chassis, PSU, cooling, and PCIe system are needed regardless. The purchase remains gated on the software compile/port milestone and must include a meaningful acceptance/return window or credible individual-card resale value.

The complete system's acceptance sequence is:

1. Confirm all six cards are genuine, 32GB, visible, and thermally/power stable.
2. Run the one-card GLM smoke test.
3. Run the two-card distributed GLM test.
4. Run the six-card model-load and short-generation test.
5. Validate long-context correctness, tool-call behaviour, and sustained power/thermal operation.

The system must also have a credible fallback workload, such as ordinary GLM-5.2 via llama.cpp/RPC or other large-MoE inference, if DS4 GLM-5.2 fails.
