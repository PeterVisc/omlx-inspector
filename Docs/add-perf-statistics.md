# add perf statistics

Project: oMLX Inspector. Saved November 27, 2026.

Status: desired future enhancement. PGV explicitly wants to return to this idea. This note preserves the design discussion; implementation has not started.

## Goal

Extract and aggregate useful performance evidence from the existing oMLX log records, while keeping every statistic connected to its supporting records.

## Scope and boundaries

- Start with a **user turn**, with its individual inference requests underneath it.
- Support **one inference** for investigating a particular slow request.
- Support a **selected time range** for examining an experiment or period of activity.
- Use **model** as a filter and comparison grouping within the selected scope. Model-only totals mix workloads with different context sizes, cache reuse, and concurrency.

## Presentation

- Add a third full workspace mode: **Executions / Log Records / Performance**. Prefer this to another narrow optional column.
- A **Performance →** link on a user turn opens Performance scoped to that turn.
- An inference in Performance links to its supporting source records.
- Preserve execution, record, and performance selections when switching views.
- Scope bar: turn or time range, model filter, included inference count, and visible missing/ambiguous measurement coverage.
- Summary: wall time, inference count, observed prompt/generated token counts, median TTFT, and generation throughput.
- Sortable inference table: inference, model, prompt tokens, cached tokens, TTFT, duration, and generation rate.
- Initial charts: **TTFT versus prompt size** and **generation rate versus context size**, distinguishing concurrent activity where evidence allows.

## Useful performance areas

- Responsiveness: time to first token, inference duration, and gaps between inferences.
- Prompt processing and cache reuse: cached/uncached tokens and available processing timings.
- Generation performance across models, context sizes, and concurrent workloads.
- Cache overhead: lookup, reconstruction, restore, and store costs where logged.
- Model loading, eviction, and switching costs.
- Whole-turn accounting: inference intervals and between-inference intervals.

## Accounting rules

- Distinguish server-reported metrics, timestamp-derived intervals, and inferred associations.
- Keep **wall time** separate from **accumulated inference duration**: concurrent requests overlap.
- Label gaps **between-inference time**. The oMLX log alone cannot reliably divide these into tool execution, harness work, and waiting.
- Separate or qualify warm-cache/cold-cache and concurrent/isolated comparisons.
- Report counts and missing/ambiguous coverage alongside aggregates; do not silently treat missing measurements as zero.
- Leave ambiguous request associations unassigned and preserve the current source-verification guarantees.
- Use the existing read-only evidence index; this enhancement should not require modifying oMLX or Hermes.
