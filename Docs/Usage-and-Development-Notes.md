# Internal usage and development notes — 0.3.0

Preserved from the pre-release README on November 27, 2026. This internal reference retains detailed behavior, local workflows, and historical observations; it is excluded from the planned public release. Historical verification claims are not new verification of version 0.3.0. See the [public README](../README.md) for the introductory guide.

---

# oMLX Inspector

A native, local, read-only macOS diagnostic application for oMLX inference activity. Version **0.3.0** adds a complete log-record browser and improves reconstruction of interleaved activity. Hermes, oMLX, and their logs are never modified.

## Open and navigate

Installed application: `/Users/petervisc/Applications/oMLX Inspector.app`

Open an existing log with **⌘O**. The picker initially points to `~/.omlx/logs`. Choose a user turn on the left, an event in the timeline, and its representation in the Inspector. Card selection never requests scrolling. Arrow keys navigate events; explicit related-event and search navigation reveal their targets.

## Executions and Log Records

The toolbar switches between **Executions** (the existing conversation/turn timeline) and **Log Records** (two columns: original records and their details, with no execution timeline). Both use the same source generation and read-only evidence index. Switching modes preserves the execution selection and record selection independently.

**Log Records** includes every framed record, including TRACE/DEBUG scheduler activity, cache messages, model loading, completion INFO summaries, and records with no derived execution event. Each row shows timestamp with milliseconds, level, logger, line number, preview, and a request ID when the known record syntax contains one. Multiline output remains one record. The header's bracketed context is preserved and shown when populated.

Select **Structured** to explore the full request JSON or, for ordinary text records, a metadata object containing the complete body. **Source** shows the exact original bytes decoded as text, verified against the source digest. Nothing is deduplicated or history-suppressed in record details. Copy includes the complete representation. Structured field expansion and selection are retained per record during the source session.

Level and logger filters narrow the list. **⌘F** searches complete source records within those filters and the current Clear Display boundary, with the first 200 matching records returned. Records use 200-row pages; keyboard navigation, search, and explicit event-to-record navigation reveal the relevant page. Click selection stays stationary.

**View log record →** in an execution's Inspector opens its exact parent source record, even for a user message or tool event extracted from a larger incoming request. When viewing **Source → Completion INFO**, the link opens that separate completion record. **Return to executions →** returns to the preserved execution selection. Hidden source records are revealed by restoring history, and record filters are reset for this explicit navigation.

Monitoring, Return to Live, Clear Display, Show History, rotation handling, and selection restoration work in either mode. Clear Display resets record filters; a growing trailing record reappears when its source evidence changes. Reopening restores record selection only when inode and digest agree. Record filters are session state.

- **Readable = Understand.** Request summaries show actual message deltas, tool counts, request-setting changes, reported prompt/generated tokens, context growth, server completion duration and finish reason, and separately labeled scheduler elapsed time when association is unambiguous. Uncertain comparisons and inferred scheduler links are labeled.
- **Structured = Investigate.** Expand native objects and arrays, inspect indexed message roles, and select a field to read or copy its complete value. Large strings stay collapsed in the outline. NEW identifies messages added since an exact-prefix predecessor. Expanded nodes and the selected field remain associated with each event during the current source session.
- **Source = Verify.** The exact original log record, protected by byte range and SHA-256 verification. Source is never replaced by the interpretation. When completion metadata is associated, **Original event / Completion INFO** selects either exact record; Structured continues to represent the original event.
- **View result / View call** follows an explicit tool-call ID within the inferred conversation. **Previous request** opens the comparison baseline. A possible history-reset baseline is explicitly labeled **Comparison candidate**.
- **Copy** copies the complete representation, including content not yet displayed. Full text is shown in successive Load more increments. Copy value copies the complete selected Structured field.

## Turn header

The header shows **Peak context** (the largest reported prompt-token count across the entire turn) and **Turn duration** (wall time from the first observed incoming request to the last associated terminal completion, including the intervals between inferences). Hover either metric for its evidence boundaries. Peak context includes input history and tools, excludes newly generated tokens, and is not the configured context limit. If some counts are missing, the label becomes **Peak observed context**. Without an established terminal completion, timing is labeled **Observed span** to the latest evidence; it is not a running clock or a claim that the turn finished. The row ends with **Inferences**, the total observed inference requests in the turn. These totals are independent of event filters and timeline pages.

Selected timeline cards use a deeper blue fill and fine blue outline in both appearances. Their dimensions and stationary selection behavior remain unchanged.

## Inference completion evidence

The right end of each inference header shows the server-reported finish reason: **Tool calls**, **Stop**, **Length limit**, or a readable form of another reported value. The small link symbol denotes an inferred association; its help text explains the evidence. **Finish unavailable** means the record or finish reason is unavailable or cannot be reliably associated. No reason is guessed from generated syntax or a scheduler's `stop`.

Unparseable or unassociated completion summaries now remain available under the existing **Log diagnostics** entry. The Inspector explains why association was refused, and Source preserves the original INFO record with digest verification. The status warning points to these diagnostics; no completion card is inserted into a user-turn inference sequence. This includes orphan, duplicate, overlapping/unresolved, missing-evidence, and disagreeing summaries.

Request cards append the reported prompt-token count. Readable's **Context & Execution** distinguishes observed counts/reason/duration, derived prompt-token change, and inferred request association. A completed inference requesting tools does not prove those tools executed successfully; separate agent-reported calls/results retain that purpose.

INFO records lack request UUIDs. Association requires a single isolated incoming HTTP request through its completion record, an unambiguous scheduler association, an explicitly UUID-linked scheduler finish/output, matching model and prompt/generated token counts, and consistent timing. The server summary must arrive within five seconds of generated output; server duration must fit between scheduler elapsed and incoming-to-summary elapsed, allowing 0.02 seconds for printed rounding. Model-load delay is therefore not mistaken for server inference duration.

Any overlap, including a new request after scheduler finish but before the preceding server summary, suppresses completion association for the affected requests. Disagreement and missing evidence remain unavailable. A missing summary can conservatively leave later requests ambiguous until the outstanding lifecycle count drains or a new source generation starts. These constraints may omit valid metadata rather than associate it incorrectly. Server duration retains its logged precision; no extra precision or missing metrics are invented.

Confirmed cancellation can retire an outstanding lifetime so later isolated requests recover normally. This requires a UUID-linked engine generator abort followed by completed scheduler cleanup or orphan-collector cleanup, a previously unambiguous incoming association, and no possible earlier completion summary for that active request. An enqueued abort alone is insufficient. Duplicate or late cleanup cannot consume another request's lifetime. The original cancellation evidence remains in Log diagnostics; no successful completion or finish reason is invented, and requests that actually overlapped remain ambiguous.

## Shared history and background notifications

Exact earlier request histories remain available as compact comparison checkpoints when a conversation branches. A recognized branch reuses the earlier conversation and suppresses its retained tool history in the timeline, while the new user-message turn and inference remain separate. Readable and Previous request use that ancestor as the comparison baseline; Structured and Source still contain every original request field and message.

Reusing an older checkpoint requires unchanged history up to a user-message fork on its descendant branches. Matching opening text or tool-call IDs alone is insufficient. Rewritten/compressed tool history and ambiguous ancestors remain separate; no fuzzy or global tool-ID deduplication is applied. Only active history heads retain full message-fingerprint arrays.

An identical complete history that includes assistant/tool context may reuse one already-inferred conversation and is labeled **Repeated request history (retry or replay)**. Each incoming inference remains distinct. Opening-only duplicate prompts stay separate because they can be independent sessions. Duplicate checkpoints within the same established group/turn no longer make later continuation ambiguous; distinct origins and different models remain separate. Readable and the request Inspector explain why a predecessor was accepted or refused. A unique rewritten-history candidate with the same latest user message can be opened for comparison without merging conversations.

Scheduler admission can be associated with the sole unmatched incoming request even when older requests are running, provided every already-active scheduler UUID is attributed. Output then follows its explicit scheduler UUID back to that request. Multiple unmatched arrivals or an unattributed active scheduler request still prevent association. This improves output continuity under concurrency without relaxing the stricter, isolated-lifetime requirements for completion INFO metadata.

Messages that explicitly identify themselves as Hermes gateway background-process completion notifications receive a concise **Background process notification** label and a matching request description. The original message role and contents are preserved. This identifies the reported notification, not independent proof of tool execution, and does not relax scheduler/completion correlation.

## Monitoring and historical browsing

The waveform toolbar toggle enables **Monitor Log**. Monitoring defaults on, reads only appended bytes, and runs only while the application is open. Idle checks occur once per second. Monitoring does not imply automatic scrolling.

**Return to Live** (⇧⌘L) selects and follows the newest indexed event and resets the category to All events. Scrolling, selecting a card or turn, searching, or changing a category pauses following. New activity accumulates behind a visible new-event count while you inspect history. **Pause** stops following without stopping ingestion. Following always starts paused after relaunch.

An unfinished line is marked **Partial record pending**. The last framed record is provisional; additional lines extend its existing event rather than duplicating it. The application does not fabricate record boundaries or missing output.

## Clear Display

**Clear Display** in the toolbar (**⌘K**) hides all currently indexed activity and clears the selection. It enables monitoring and following, with the event category set to All events, so arriving activity is immediately visible. The log and its full evidence index remain untouched. An output that grows, a newly linked result, or completion metadata arriving for an already-started request also appears after clearing.

**Show History** restores the full indexed history immediately and pauses following. Reopening, reindexing, or relaunching also restores history; the cleared boundary is temporary. A new source generation starts a fresh view. While cleared, search covers only the displayed activity. Explicit navigation to a hidden previous request or related event restores history so the requested evidence can be inspected.

Continuation relationships and inference numbering still use the full evidence. Turn-header metrics likewise describe the entire parent turn, even when earlier cards are hidden. Clearing again establishes a fresh boundary.

## Search and filters

**⌘F** searches complete event content across all turns, including request fields, tool definitions, messages, arguments, results, identifiers, and URLs. Search is literal, case-insensitive, and performed off the main thread. Click a result to navigate directly to the event. Results are limited to the first 200 matching events; refine the query when the limit is shown. A notice identifies results taken before newly arrived source content. Search queries are not persisted.

The timeline's **Show** menu selects all events, requests, tools/results, model output, errors/warnings, or messages. Filters only affect visibility, never source data. A selected hidden event remains in the Inspector until another is selected. Carried assistant context can be enabled in View Options.

## Rotation and recovery

Replacement, truncation, same-length rewrites, and changes at the previous file boundaries create a separate source generation. During historical browsing, a notice retains the old view and offers **Open current log**. If a rotated file with the same inode is still in the directory, historical evidence is read from that file and it becomes available in View Options → Previous log files. While actively following, the new generation opens automatically.

Missing sources are retried. Evidence that has been deleted or overwritten cannot be recovered; the Inspector reports unavailability instead of trusting stale offsets. Selected records always undergo digest validation. Generation detection checks inode, length, modification date, and previous head/tail bytes; arbitrary in-place rewrites elsewhere are detected when their evidence is accessed, not proactively across the entire file.

**⌘R** rebuilds the current source index. Appearance, representation, category, carried-context visibility, monitoring preference, last source, and last selection persist. Restoring a selection requires matching inode and source-record digest. Expanded Structured branches are session state, not disk-persisted preferences.

## Architecture and limits

The file reader streams 64 KiB chunks into an in-memory evidence index. It retains compact metadata, bounded previews, and source offsets/digests for every record, plus derived event metadata, conversation fingerprints, and the unfinished record; full request/output bodies are loaded on demand. Incremental history lookup uses hashed message-prefix chains. No SQLite, database service, network, telemetry, privileged helper, or background launch agent is used.

- No whole-file size limit. The verified mixed synthetic source exceeds 2 GiB. Index memory grows with the number of records, derived events, and conversation histories, not the size of retained full bodies.
- Restart rebuilds the index; no private log content is cached to disk.
- A single record has a 64 MiB safety ceiling. Exceeding it stops that update and pauses monitoring with an explicit error; previously indexed evidence remains available. On initial loading, the error instead explains that no partial index was opened. Neither path skips records or modifies the source log.
- Very long individual turns use 200-event pages to keep the proven stable card layout responsive. No events are omitted; inference numbering is retained across pages. Verified against the actual 42-inference / 207-event code-review turn and a synthetic 125-inference / 499-event turn, including incremental ingestion and access to the final evidence.
- Incoming request/scheduler association remains inferred when no shared identifier exists. Concurrent ambiguous requests remain unpaired; individually attributable admissions can still be followed while older identified requests run. Tool results are agent-reported evidence, not independent execution telemetry.
- Context-reset candidates never merge conversations. No token counts are estimated from characters.
- Plain-text generated output can imitate native log headers; that ambiguity cannot be eliminated by the inspector.
- Search scans relevant evidence on demand, so very large event populations can take time. It is cancellable and does not block the interface.
- Full accessibility certification, prolonged production soak, and exhaustive pathological-log testing belong to subsequent verification and polish. Export and automatic anomaly detection are not included.

## Build and tests

Requires Apple Silicon, macOS 27+, and the installed Swift/macOS SDK. The verified toolchain is Xcode 27.2 / Swift 6.4.2.

```sh
cd /Users/petervisc/git_root/omlx-inspector
./Tools/build.sh
INSPECTOR_TEST_LOG=/Users/petervisc/.omlx/logs/server.log.2026-11-20 \
INSPECTOR_COMPLETION_LOG=/Users/petervisc/.omlx/logs/server.log.2026-11-21 \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test -c release
```

Output: `build/oMLX Inspector.app`, locally ad-hoc signed and verified. No machine-wide development-tool configuration changes are made. Both app build methods use the recursive Swift source list in `Tools/source_files.py`; nested source folders and paths containing spaces are included. Verify discovery with `python3 Tools/test_source_files.py`. The Xcode project is regenerated with `python3 Tools/make_project.py`; the direct compiler build remains the supported path because this machine's Xcode build launcher has a framework mismatch.

For restricted build hosts, set `CLANG_MODULE_CACHE_PATH` and `SWIFT_MODULECACHE_PATH` to a writable directory, and `INSPECTOR_DISABLE_COMPILER_SANDBOX=1` when nested compiler-plugin sandboxes are unavailable. This changes only that build invocation. The direct build clears build-product extended attributes before signing. `INSPECTOR_BUILD_DIR` optionally places the application outside the checkout; use a directory outside cloud-synced Documents when the file provider reintroduces Finder metadata that invalidates strict signing checks. For SwiftPM verification on such a host, the tested fallback is `--build-system native -debug-info-format none --disable-sandbox`, with `--cache-path`, `--config-path`, and `--security-path` in writable scratch directories.

Optional large-file test (creates and deletes its own disposable 2 GiB log):

```sh
INSPECTOR_LARGE_LOG_BYTES=2147483648 \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test -c release
```

`Tools/benchmark.swift` is a standalone optimized indexing benchmark; compile it with `Sources/InspectorCore/*.swift`. `Tools/ui_fixture.py` creates/extends/rotates only disposable logs under `build/verification` for native monitoring checks. Neither is an application dependency.

See [verification](VERIFICATION-Historical.md), [Phase 2 decisions](Phase-2-Implementation.md), and [review handoff](Phase-2-Handoff.md).

Version 0.3.0's changes, measurements, and review instructions are in [Log Records review](Log-Records-Review.md).
