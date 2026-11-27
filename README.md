# oMLX Inspector

A native, local, read-only macOS diagnostic application for oMLX inference activity. Version **0.2.7** implements Phase 2 on top of the approved native UX. Hermes, oMLX, and their logs are never modified.

## Open and navigate

Installed application: `/Users/petervisc/Applications/oMLX Inspector.app`

Open an existing log with **⌘O**. The picker initially points to `~/.omlx/logs`. Choose a user turn on the left, an event in the timeline, and its representation in the Inspector. Card selection never requests scrolling. Arrow keys navigate events; explicit related-event and search navigation reveal their targets.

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

The file reader streams 64 KiB chunks into an in-memory evidence index. It retains compact event metadata, source offsets/digests, conversation fingerprints, and the unfinished record; full request/output bodies are loaded on demand. Incremental history lookup uses hashed message-prefix chains. No SQLite, database service, network, telemetry, privileged helper, or background launch agent is used.

- No whole-file size limit. The verified mixed synthetic source exceeds 2 GiB. Index memory grows with the number of relevant events and conversation histories, not total source bytes.
- Restart rebuilds the index; no private log content is cached to disk.
- A single record has a 64 MiB safety ceiling. Exceeding it stops that update and pauses monitoring with an explicit error; previously indexed evidence remains available. On initial loading, the error instead explains that no partial index was opened. Neither path skips records or modifies the source log.
- Very long individual turns use 200-event pages to keep the proven stable card layout responsive. No events are omitted; inference numbering is retained across pages. Verified against the actual 42-inference / 207-event code-review turn and a synthetic 125-inference / 499-event turn, including incremental ingestion and access to the final evidence.
- Incoming request/scheduler association remains inferred when no shared identifier exists. Concurrent ambiguous requests remain unpaired. Tool results are agent-reported evidence, not independent execution telemetry.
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
  INSPECTOR_COMPLETION_LOG=/Users/petervisc/.omlx/logs/server.log \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test -c release
```

Output: `build/oMLX Inspector.app`, locally ad-hoc signed and verified. No machine-wide development-tool configuration changes are made. Both app build methods use the recursive Swift source list in `Tools/source_files.py`; nested source folders and paths containing spaces are included. Verify discovery with `python3 Tools/test_source_files.py`. The Xcode project is regenerated with `python3 Tools/make_project.py`; the direct compiler build remains the supported path because this machine's Xcode build launcher has a framework mismatch.

Optional large-file test (creates and deletes its own disposable 2 GiB log):

```sh
INSPECTOR_LARGE_LOG_BYTES=2147483648 \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test -c release
```

`Tools/benchmark.swift` is a standalone optimized indexing benchmark; compile it with `Sources/InspectorCore/*.swift`. `Tools/ui_fixture.py` creates/extends/rotates only disposable logs under `build/verification` for native monitoring checks. Neither is an application dependency.

See [verification](VERIFICATION.md), [Phase 2 decisions](Docs/Phase-2-Implementation.md), and [review handoff](Docs/Phase-2-Handoff.md).
