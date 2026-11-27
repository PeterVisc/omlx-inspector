# Phase 2 implementation decisions — November 20, 2026

Peter explicitly approved Phase 2 after evaluating version 0.1.5 and requested autonomous execution.

## Scope and approach

Preserve the approved timeline, event hierarchy, and three Inspector representations. Add native controls for monitoring/following, search, category/error filtering, and request context metrics. Card clicks never request scrolling. Following is opt-in and pauses on historical navigation or manual scrolling.

Replace bounded whole-file reopening with a streaming, byte-offset event index. Retain only compact evidence metadata, conversation fingerprints, and the unfinished trailing record; load full evidence on demand. Poll metadata while the app is open, reading only appended bytes. No service, network connection, database, or observed-environment changes.

Keep the last record provisional until another native header establishes its boundary. On append, regenerate its interpretation rather than duplicating it. Detect rotation, truncation, and rewrite; keep generations separate, expose recovery status, and offer rotated files that still exist. Never silently use offsets against a different file generation.

Search full event content off the main thread, with cancellation and bounded results. Filters change visibility only. Request comparisons use exact-prefix evidence where available; possible context resets must be labeled uncertain and must not merge conversations. Display scheduler token counts and elapsed time only with their correlation qualification.

Persist appearance, representation, filters, monitoring preference, last source and selection. Following starts paused after relaunch. A reopened file must validate its generation before restoring selection. Do not persist source text or search queries.

## Verification

Retain existing parser and Inspector tests. Add chunk-boundary, split UTF-8, provisional-tail, append equivalence, idle refresh, rotation/truncation/rewrite, malformed record, duplicate tool-ID, search, filters, and context-metric tests. Exercise a multi-gigabyte synthetic source outside the repository, as well as real oMLX logs read-only. Build, sign, install, and inspect the native app. Verify live following versus historical browsing on a disposable synthetic log only.

## Deliberate limits

No persistent database or cached copy of private log content. Restart rebuilds the in-memory index. A per-record safety ceiling remains explicit. Deleted/overwritten source evidence cannot be recovered; existing rotated files remain available. Plain-text logs cannot unambiguously frame output that perfectly imitates native headers. No Phase 3 claim of exhaustive production soak or accessibility certification.
