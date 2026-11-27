# Historical verification record — through 0.2.7

Archived on November 27, 2026. The newest entry below covers **0.2.7 (14)**; the current application version at archival is **0.3.0 (15)**. These dated regression results and delivery notes describe earlier builds, not current-release verification. Entries are preserved as historical evidence, including superseded limitations and workflow instructions.

For the separate 0.3.0 review record, see [Log Records review](Log-Records-Review.md). This archive is internal documentation and is excluded from the planned public release.

---

# Shared-history branch grouping — November 21, 2026

Version **0.2.7 (14)** built, installed, signature-verified, and left running.

- Preserved compact earlier request checkpoints instead of discarding them when a conversation advances. Unique exact ancestry now supports user-message branches; current head hashes validate that the divergence is a new user message, not rewritten tool/assistant history. Duplicate candidate ancestors remain ambiguous. Reset comparisons continue to use current heads only.
- The full real log retains **82 inference requests** while displayed tool calls fall from **219 to 158**, removing the duplicated block of 61. The original review still has **42 requests, 61 tool calls, 207 visible events, 179,590 peak context, 28m 30.8s, and final Stop**.
- The request at line **17289** is now a separate **Background process notification · proc_83ecb8f3fb31** entry within the review's inferred conversation, with **one inference and zero tool calls**. Its request retains 104 messages and adds the review's final assistant response plus the notification: **106 total, 2 new, 19 tool definitions**. Structured retains all 61 historical call objects and 61 results; Source remains the original TRACE record.
- **76 tests passed, zero failures; one optional multi-gigabyte test skipped** (77 discovered, release suite, both native logs enabled, 11.542 seconds). Seven new tests cover sibling notifications, correct ancestor/settings comparisons, partial incremental ingestion and Clear Display, ambiguous longest matches, changed histories and ordinary background text, compact checkpoint storage over 100 requests, compressed tool history, and the actual notification. Existing cancellation recovery, nine-completion Qwen, Gemma, Structured, and 125-inference/499-event tests passed.
- The first full-log test caught a compressed later request sharing the original opening; an added user-fork safeguard prevents that request from being merged into the original review. The regression verifies unchanged original counts and preserves conservative handling of rewritten evidence.
- Native UI: confirmed the duplicate sidebar entry is gone, the notification appears under the original conversation, its timeline contains only the notification and inference cards, and Readable displays the ancestor-based summary. Expanded historical assistant fields in Structured; Previous request navigated directly to Request 42 on page two with its original totals and Stop. Returned to the notification request in Readable with monitoring active.
- Completion metadata for the overlapping notification remains unavailable. This change improves conversation grouping without relaxing incoming-request/scheduler/INFO association rules. Existing layout, event types, raw evidence, live monitoring, and tool-result linking remain intact.

No Hermes/oMLX source, configuration, native logs, or external utilities were changed. Independent review documents remain untouched.

---

# Turn inference count — November 21, 2026

Version **0.2.6 (13)** built, installed, signature-verified, and left running.

- Added **Inferences** after Peak context and Turn duration using the existing compact metric style and full-turn request count. It is independent of timeline filters, pages, and the Clear Display boundary. Existing narrow-layout fallback includes the new metric.
- Native visual and accessibility verification on the actual code-review turn: **Peak context 179,590 tokens · Turn duration 28m 30.8s · Inferences 42**, with Request 42 retained on page two and monitoring active.
- App build and diff checks passed. No new tests or core-suite rerun for this presentation-only change; request counting and evidence reconstruction are unchanged.

---

# Cancellation recovery and long turns — November 21, 2026

Version **0.2.5 (12)** built, installed, signature-verified, and launched.

- Root cause: a canceled request at 14:16 left both an active scheduler UUID and an unresolved incoming lifetime in the index. This suppressed associations for later isolated requests, including the complete 14:20 code-review turn. The length of the turn itself was not a record or inference limit.
- Inspected the installed oMLX generator, scheduler, and orphan-collector cleanup implementation read-only. Recovery requires an engine abort plus confirmed cleanup for the same UUID; an enqueued abort is not treated as completed cleanup. Duplicate, unknown, malformed, late, and potentially already-completed cancellations cannot drain a later incoming lifetime. Genuine overlap remains unavailable rather than being retroactively guessed.
- **69 tests passed, zero failures; one optional multi-gigabyte test skipped** (70 discovered, release suite, both actual logs enabled, 11.376 seconds). The existing nine-completion Qwen and November 20 Gemma/large-Structured regressions also passed.
- Full native `server.log`, without slicing away earlier activity: the original code-review turn reconstructs **42 requests, 42 generated outputs, and 42 associated completion summaries**. The first 41 report `tool_calls`; the final one reports `stop`. Peak prompt context is **179,590 tokens** and elapsed turn duration is **1,710.846 seconds**, displayed **28m 30.8s**. The final request is `408776e9-f950-4b08-b052-862ef345c0a9`.
- Added a **125-inference / 499-event** synthetic turn, ingested one inference at a time. Full and incremental indexes agree, all 124 tool results remain linked, final output remains searchable/readable, and Clear Display preserves the later continuation sequence. This test completed in approximately **1.13 seconds**; it is not a formal GUI latency benchmark.
- Added partial-live-cleanup equivalence and conservative cancellation cases, including a title request that really overlaps the cancellation, duplicated cleanup, cleanup after a normal completion, malformed summaries, wrong logger/count, and an abort intent without confirmed cleanup.
- Native UI: the original turn displays all **207 events across two pages**, the recovered header totals, and **Inference 42 · Stop**. Previous-request navigation crossed from page two to page one correctly; the final inference remained accessible on return. Request 42's 104 messages and 19 tool definitions expanded/collapsed promptly in Structured. Source → Completion INFO showed the original summary with 179,590 prompt tokens, 683 generated tokens, 19.78 seconds, and `stop`.
- Left the installed app running on the original code-review turn, Request 42, Readable, page two, with monitoring active. The existing visual design and paging remain unchanged. Ambiguous or genuinely absent completion evidence still remains unavailable; this fix does not manufacture missing telemetry.

No Hermes/oMLX source, configuration, native logs, or existing utilities were modified. Independent review documents were left untouched and outside the implementation commit.

---

# Focused robustness fixes — November 21, 2026

Version **0.2.4 (11)** built, installed, signature-verified, and left running on the real current log with monitoring enabled. Existing layout, inference grouping, and controls are unchanged.

- Rejected completion summaries now produce existing diagnostic events in the unattributed Log diagnostics group, a concise status warning, and an Inspector explanation. Their original INFO records remain digest-verified and searchable. No completion card enters a user-turn inference sequence; accepted associations and their criteria are unchanged.
- Filter changes explicitly pause following through `Workspace.setFilter`. Internal category assignments no longer pause following implicitly. Return to Live and Clear Display retain their established All events / follow behavior.
- Both build methods share recursive source discovery. A separate Python regression check covers nested folders, spaces, deterministic ordering, and exclusion of tests and non-Swift files.
- Typed oversized-record errors distinguish initial-load failure from an interrupted monitoring update. Initial loading does not claim a partial index exists; if another snapshot is displayed, the alert says it remains available. Monitoring pauses with an explicit retained-evidence message. The 64 MiB ceiling and transactional indexing remain unchanged; no records are skipped.
- **61 core tests passed, zero failures; one optional multi-gigabyte test skipped** (62 discovered), with both actual-log suites enabled. The build-discovery regression also passed. New checks cover orphan/malformed/mismatched/overlapping completion evidence, no inferred outcomes, no diagnostics in inference turns, provisional record deduplication, search, Clear Display, digest rejection after rewrite, and an actual oversized record on initial load and incremental refresh. The latter confirmed no committed index advance or source modification and continued access to previously indexed evidence.
- Native UI verification: real unassociated INFO records were available in Log diagnostics with Source and the association explanation. A disposable orphan/malformed fixture displayed both records correctly. Changing to Model output paused following; Return to Live restored All events and following. Clear Display then showed only a newly appended diagnostic while continuing to follow. Opening a disposable oversized file displayed the new first-open error and retained the prior snapshot.
- The app was returned to the actual current log. The user's selected code-review interaction, Source representation, and active monitoring were observed at completion. Native UI automation briefly detected concurrent user interaction; a fresh state read resolved it, and the final user selection was preserved.
- Real-log association remains deliberately conservative: the current source contains summaries rejected because request lifetimes are overlapping or unresolved. They are now inspectable instead of silently omitted. This pass does not relax correlation or assert missing token counts or outcomes.

No Hermes/oMLX configuration, native logs, or external utilities were modified. The independent review and assessment documents were left untouched and outside the implementation commit.

---

# Clear Display — November 21, 2026

Version **0.2.3 (10)** built, installed, signature-verified, and launched.

- Added a labeled Clear Display toolbar button and ⌘K. The view clears immediately, including navigator counts and the Inspector; monitoring/following remain active. Show History restores indexed evidence without reloading. No log is deleted or truncated.
- **58 tests passed, zero failures; one optional multi-gigabyte test skipped** (59 discovered, release suite, both actual log checks enabled). Added coverage for unchanged canonical history, repeated clearing, updated existing evidence/metrics/completions/links, generation changes, and continued raw/structured inspection and scoped search against the native Qwen log.
- Native UI: cleared the actual 19-request / 28-tool-call log, confirmed the empty waiting state, and restored all history. The existing Source representation was retained.
- Live UI test used only a project-owned disposable log. Clearing during a pending inference, then appending its output and completion, displayed the updated request and generated output with Tool calls while the old user-message card stayed hidden. Clearing again, then appending a tool-result continuation, displayed four relevant cards with original Inference 1/2 grouping and the dynamic continuation description. Full-turn header metrics remained intact.
- Show History restored all seven fixture events. Repeated ⌘K cleared them; Return to Live did not resurrect hidden history. Reindex restored all seven events and removed the temporary boundary. The application was returned to the real current log, monitoring enabled, Source selected, with history visible.
- The cleared boundary exists only for the current source session. It retains compact evidence revisions, not copied request bodies. Explicit navigation to hidden related evidence restores history; source-generation changes reset the boundary. No Hermes/oMLX source, configuration, actual logs, or existing utilities were modified.

---

# Turn header and selection — November 21, 2026

Version **0.2.2 (9)** built without compiler warnings, installed, signature-verified, and launched.

- Added compact peak context and turn duration below the title, replacing the repeated interaction/correlation sentence. Values use the full turn rather than the visible filter/page. Hover help explains the observed boundaries and inferred associations.
- Peak context is the maximum reported prompt count, not a sum or the final request alone. Missing counts use “Peak observed context.” Completed duration spans first incoming request to last associated terminal server completion; pending/tool-call-only/unknown finish states show “Observed span.” It includes tool-result round-trip gaps but cannot measure time outside the oMLX evidence.
- Native Qwen nine-inference verification: **95,895 tokens / 431.905 seconds**, displayed **7m 11.9s**. Native Gemma date/time turn: **15,214 tokens / 2.354 seconds**, displayed **2.4 s**.
- **54 tests passed, zero failures; one optional multi-gigabyte test skipped** (55 discovered, release suite, both real logs enabled). New checks cover an earlier context peak, gaps across midnight, missing counts, tool-call-only spans, pending continuation withdrawing a completed-duration label, invalid timestamps, and both real turn totals.
- Light/dark screenshots verified readable header values and stronger blue selection with a fine outline. Ordinary card selection preserved the timeline scrollbar at **0.6018965517241379**. Appearance was restored to System.
- A desktop automation submenu attempt timed out; reconnecting and opening the parent submenu explicitly resolved it. The application remained running, with its main thread idle in the native event loop; subsequent dark-mode and restoration checks completed normally.
- Existing log parsing, correlations, timeline hierarchy, inspection data, and live/history behavior were not changed. No Hermes/oMLX files or actual logs were modified.

---

# Inference completion refinement — November 21, 2026

## Delivery

Version **0.2.1 (8)** is built, installed, signature-verified, and running at `/Users/petervisc/Applications/oMLX Inspector.app`. This is a focused Phase 2 refinement: existing event types, execution groups, tool relationships, and timeline navigation remain intact. No completion cards were added.

## Evidence and correlation

- Inspected actual native INFO, scheduler, and TRACE records, plus the installed oMLX server's completion logging code. All nine Qwen scheduler finishes say `stop`, while the server reports eight `tool_calls` and one `stop`; only the server value supplies the completion label.
- Association remains explicitly inferred because server INFO lacks a request UUID. It requires one isolated incoming-to-summary lifecycle, an unambiguous scheduler association, UUID-linked finish/output, identical model and prompt/generated counts, and consistent timing. Overlap, missing links, count/model disagreement, or an out-of-window summary leaves completion metadata unavailable.
- Timing permits at most five seconds from output to INFO and 0.02 seconds of duration rounding. Reported server duration is bounded by scheduler elapsed and incoming-to-summary time. This accommodates the first Qwen request's model-loading delay without conflating the timings.
- A missing summary can conservatively prevent subsequent associations until outstanding lifecycles drain or a new source generation starts. This is an intentional false-negative preference; it does not shift summaries onto later requests.
- Completion source references have independent byte-range/SHA-256 checks. Source offers Original event and Completion INFO; original request JSON, generated output, and Structured trees are unchanged.

## Automated verification

**50 tests passed, zero failures; one optional multi-gigabyte test skipped** (51 discovered, release suite, 2.28 seconds). Both real-log test inputs were enabled. The prior Phase 2 large-file verification remains historical evidence; it was not repeated for this targeted change.

- Actual November 21 Qwen: nine known request UUIDs matched independently against expected prompt tokens, generated tokens, durations, finish reasons, output associations, and original INFO records. Eight `tool_calls`, then one `stop`. Indexing plus all nine request-detail/tree reads took approximately **0.31 seconds** in the test process.
- Actual November 20 Gemma: the tool-call inference reports **15,165 prompt tokens / 12 generated / 0.99 s / tool_calls**; Request 2 reports **15,214 / 32 / 1.02 s / stop**, with a derived **+49** prompt-token change. Scheduler elapsed remains separately available (0.929 s and 0.975 s respectively). Contrary to a possible assumption, these Gemma completions are present in this native log.
- Synthetic checks cover unknown finish reasons, missing finish reason, malformed/missing summary, duplicate summary, model/token/timing mismatch, concurrent requests, HTTP-lifetime overlap after scheduler finish, recovery after overlapping lifecycles drain, and missing summaries not shifting associations.
- Incremental partial/provisional completion is equivalent to full indexing, keeps event identity, and adds no events. Completion-record rewrites fail digest validation independently of the unchanged request record.
- Existing reconstruction, Structured round-trip/large-request, message deltas, search, filtering, rotation, cancellation, and incremental-reading tests passed.

## Native application verification

- Right-aligned subtle Tool calls/Stop labels and compact prompt counts were visually checked on the real Qwen timeline, including the final Stop header. The 59-event timeline remains 59 events.
- Readable displayed the exact counts, completion duration/reason/status, distinct scheduler elapsed, inferred association, and tool-execution qualification.
- Source → Completion INFO displayed the exact first Qwen summary, including additional original INFO fields; Original event remained the original TRACE request. Its displayed source line range switched accordingly.
- Large Qwen Request 9 (30 messages, 20 tool definitions, 95,895 prompt tokens) remained navigable. Tool definitions expanded, and expanded state/selected tools field survived Readable → Structured switching. The earlier Gemma Request 2 still exposed eight messages and the two NEW messages.
- Selecting the final request in a manually scrolled timeline left its scroll position at 1.0. Existing stationary card selection was preserved.
- A project-owned disposable log first displayed Finish unavailable and unverified status despite scheduler `stop`. Appending its INFO completion while monitoring automatically updated the selected request and header to Stop, without introducing a card.
- Final installed build was relaunched, verified on Gemma, and left on real Qwen Request 1 in Readable with monitoring active and automatic following paused.

No Hermes/oMLX source, configuration, actual logs, or existing utilities were modified. UI responsiveness was exercised interactively; no formal end-to-end latency or prolonged concurrency soak claim is made. One transient accessibility read failed while changing representation; a fresh read confirmed the correct retained state and subsequent checks completed.

---

# Phase 2 verification — November 20, 2026

## Delivery

Version **0.2.0 (7)**, native arm64 macOS app, installed at `/Users/petervisc/Applications/oMLX Inspector.app`. Phase 2 was explicitly authorized after the user approved the 0.1.5 timeline behavior. The original specification is preserved.

## Automated results

- **40 tests passed, zero failures, zero skips** in the release run with real-log and large-file checks enabled (11.8 seconds). The strengthened cancellation check was subsequently rerun separately.
- Actual source reconstruction: **51 requests, 51 generated outputs, 45 structured tool calls, 15 navigation entries** in the tested snapshot. The source may continue growing normally.
- Specific Request 2 (November 20, 15:16:15): eight messages, six retained/two new; terminal arguments/result remain accessible. Structured source round trips and larger request/tool-definition coverage passed.
- Added coverage: arbitrary 17-byte chunk boundaries and UTF-8, incremental/full-load equivalence, no idle rereads, stable provisional output IDs, incomplete next headers preserving preceding evidence, rotation, missing-file return, truncation/rewrite detection, context changes and scheduler metrics, uncertain compaction without merging, one-to-one result links, full-content search and result limits, category filters, cancellation, and 3,000 independent conversations.
- A **2,148,295,928-byte** synthetic log indexed in **9.92 seconds**; appending a 62-byte record caused exactly 62 bytes of ingestion.
- Separate optimized mixed benchmark: **2,148,185,727 bytes**, **531,733 records**, **2,069 turns**, **10.23 seconds**; a 66-byte append processed in **0.0015 seconds**. Maximum resident set size was **20,512,768 bytes** (about 20.5 MB), measured for the standalone benchmark process, not the GUI. These fixtures are synthetic and do not establish performance for every event density or record size.
- The memory benchmark caught autoreleased Foundation read buffers accumulating across a scan. A chunk-scoped autorelease pool now includes both FileHandle reads and parsing. Prefix-chain lookup avoids scanning all conversations per request.

## Native UI checks

- Real log opens normally; the approved timeline and Inspector layout remain recognizable.
- Request 2's Readable view shows 15,214 scheduler-reported prompt tokens, +49 from its predecessor, 32 generated tokens, and 0.975 seconds from scheduler add to finish, all with association qualifications.
- Search for the known terminal timestamp returned both the actual tool-result event and containing request; selecting the result navigated directly to it. Tools/results filtering showed the two matching events without discarding Inspector evidence.
- Disposable synthetic log: Return to Live followed request/output 21 after append. Manual upward scrolling paused following. Request 14 remained selected and its card retained the same screen position when request/output 22 arrived; the new-event count increased by four. Card clicks did not move the viewport.
- Rotating only the disposable fixture preserved the historical view, rebound Source to the existing `.log.1` file, and offered Open current log. Opening it showed a separate new generation, without merging histories.
- Appending an incomplete request displayed Partial record pending; completing it produced one new request and removed the pending indicator.
- Relaunch restored the last source, digest-validated selection, and Source representation with following paused. Final real-log checks verified Previous request navigation and preserved Structured expansion/field selection across representation changes. The app was left on Request 2 in Readable.
- Build and strict installed signature verification passed. Native accessibility inspection sometimes reports an inconsistent monitoring-toggle name; full VoiceOver polish remains outstanding.

## Scope of assurance

No real oMLX/Hermes data or configuration was written, renamed, truncated, or rotated. All mutation/recovery tests used project-owned temporary fixtures. Log content was neither executed nor transmitted. The GUI's whole-process memory and prolonged production behavior have not been formally benchmarked; Phase 3 soak and accessibility testing remain appropriate.

---

# Historical Phase 1 verification — 2026-11-20

## Delivered

- Installed native application: `/Users/petervisc/Applications/oMLX Inspector.app`
- Source: `/Users/petervisc/git_root/omlx-inspector`
- Version: 0.1.5 (6), arm64, macOS 27+
- Status: implemented and ready for Peter's hands-on UX review. User acceptance is pending. Phase 2 has not begun.

## Stationary timeline selection — version 0.1.5

- Removed automatic scrolling on ordinary event selection. Explicit related-event navigation and arrow keys retain target-reveal behavior.
- Replaced the timeline's estimated-height native List with an eagerly measured scroll document. This removes the additional layout drift observed after removing the selection-triggered scroll. Card content, inference grouping, event IDs, and Inspector behavior remain intact; inference headers now scroll with their groups.
- Verified the installed build using the real 13-request, 12-tool-call CelticsBlog interaction. At a manually chosen midpoint, repeated request, call, and result selections left the timeline scrollbar at exactly 0.45. Before/after screenshots also showed unchanged card positions.
- Verified Down moves from a selected result to the next inference request, and View result selects the matching result. The final app remains open for hands-on review.
- Build and installed signature verification passed. The core regression suite completed with 23 passing tests and two optional real-log tests skipped; real-log UI checks are described above. No log-reading or reconstruction code changed. The eager document is scoped to the selected turn; very large individual turns have not been performance-benchmarked.

## Automated verification

25 XCTest cases passed with zero failures, including the optional integration test against the actual existing oMLX server log.

Coverage includes:

- Exact message-prefix grouping and suppression of repeated history.
- Structured tool calls and explicit tool-result ID links.
- Identical prompts in independent requests remaining separate.
- Ambiguous history matches remaining separate.
- Overlapping incoming requests not acquiring falsely certain scheduler associations.
- Multiline raw output with explicitly inferred request association.
- Malformed JSON recovery and incomplete final records.
- Unmatched results not being presented as proven success.
- Large content and escaped log-like text remaining intact.
- Source truncation invalidating detail access.
- Source append preserving a prior snapshot.
- Rewriting a record followed by appending being detected by its SHA-256 digest.
- New user turns retaining their inferred conversation relationship.
- Reasoning collapsed only in the readable representation, with original text preserved.
- Wrapped agent-reported errors yielding useful summaries while preserving full evidence.
- Inference-cycle grouping preserving every event ID, original order, and readable source reference.
- Continuation reasons and message counts derived from matched histories, including mixed tool results.
- New user messages taking precedence over older tool results in continuation descriptions.

The latest local integration test reconstructed **45 requests, 45 generated outputs, and 40 structured tool calls** across **13 navigation entries**. It loaded every event's evidence successfully in approximately **1.10 seconds**, including presentation-tree construction. This is not an end-to-end UI latency measurement.

## Timeline card cleanup — version 0.1.4

Removed the per-card summary expander and its unused state. Timeline summaries retain their compact two-line presentation; full content remains in the Inspector. Built and signature-verified the installed app, opened the real log, and confirmed timeline cards no longer expose expander controls while Structured's disclosure controls remain available. No data or correlation changes; no additional tests were needed for this control removal.

## Inspector state refinement — version 0.1.3

- Verified a deeply nested selection (`/messages/6/tool_calls/0/function/arguments`) and all five expanded ancestors survive Structured → Readable → Source → Structured.
- Verified Request 2 restores this state after visiting Request 1 and after visiting another user turn.
- Verified Request 1 independently preserves a deliberately collapsed messages array and its selected model field, without inheriting Request 2's expansion.
- Verified string character counts are absent while message, item, and field counts remain. The long-content notice now says “More content is available.” and retains Load more.
- Added a regression test resolving saved paths against a freshly parsed tree, including escaped keys, missing fields, and array-index collisions. All 25 tests pass, including the real-log checks.
- Built, installed, signature-verified, and launched version 0.1.3. Current snapshot state is kept in memory only; reopening the log or restarting the app resets it. Exact scroll offsets and loaded long-text increments are not persisted.

## Inspector refinement — version 0.1.2

- Verified the real **2026-11-20 15:16:15.578 Request 2**: eight messages, six retained, `[6] assistant` and `[7] tool` marked NEW, 21 available tools, the terminal date call, and the exact reported date in Readable.
- Verified the largest current request at **18:11:04.965**: 50 messages, 21 tool definitions, 260,600 source bytes, and 1,067 tree nodes. Its complete message-array value is 216,787 characters.
- Tests reconstruct JSON from every node and compare the complete parsed object with the original parsed request. Additional fixtures cover unknown fields, nested arrays/objects, empty values, booleans versus numbers, nulls, escaped keys, and a large Unicode system prompt. Unknown history comparisons do not claim messages are new.
- Source text for both real examples matches a fresh read of the original byte range. Snapshot reading, integrity validation, and event correlation are unchanged.
- Request 2 parsing, tree construction, and whole-object round-trip checks took approximately **0.013 seconds**; the larger request took **0.043 seconds** in the final core test run.
- Direct native UI checks: eight compact message rows visible by default; new-message labeling; assistant/tool expansion; complete system-prompt access; nested tool definition/function/parameter navigation; Left/Right expansion and collapse; complete long-value access through two Load more actions; original TRACE access.
- Light and dark appearances were visually verified, including selected NEW rows. Native selection now uses contrasting text. System appearance was restored, and the installed app was left on Request 2 with the new assistant message selected. A local screenshot is saved at `Screenshots/inspector-structured-v0.1.2.png` and excluded from version control.
- Repeated native expansion/collapse remained responsive during these checks. This is observed responsiveness, not a formal frame-time benchmark. Tree nodes are immutable and prebuilt off the main thread; expanding them only adds outline rows, never inline long-text layouts.
- As of 0.1.3, Structured selection and expansion persist across events and representations within the current snapshot. Strings containing JSON are kept as original strings rather than recursively reinterpreted. Non-JSON output uses the existing text viewer. Full VoiceOver user testing remains outstanding.


## Timeline refinement — version 0.1.1

- The parent user turn now contains numbered inference groups with a connected event spine and deeper indentation for reported tool results.
- The real date/time turn displays “Continuing after terminal result” and “2 new messages · 6 previous messages retained,” calculated from its actual message history.
- Expanded timeline cards show concise summaries; diagnostic explanations remain in the Inspector.
- Keyboard selection was verified across inference-group boundaries. Structured request JSON and exact source text remain accessible.
- Light and dark appearances were visually checked. The app's appearance preference was restored to System afterward.
- The refined application was rebuilt, installed, launched, and its installed signature verified. A local screenshot is retained at `Screenshots/timeline-refinement-dark.png`, excluded from version control because it contains real conversation data.
- The log grew naturally to 22 requests during UI review. The app reads snapshots only; no changes were made to Hermes, oMLX, their logs, or existing utilities.

## Native application checks

Observed directly in the running native app:

- Launch from the installed application bundle succeeds.
- Native file picker opens the real `server.log`; no inference requests are submitted.
- Current 3.7 MB snapshot opens in approximately **0.08–0.09 seconds**, as reported by the app.
- Simple date/time and complicated CelticsBlog histories are navigable.
- The complicated Gemma execution shows 13 requests and 12 structured calls.
- Tool-call-to-result navigation selects and displays the related evidence.
- Arrow-key selection updates the inspector, including repeated navigation through the long execution.
- Long timeline scrolling reaches the final request/output.
- A 136,322-character structured request initially shows 80,000 characters with an explicit Load more control; loading the remainder removes that control.
- Returning to a turn restores its previously selected Request 13.
- Inspector keyboard toggle changes the layout and restores the inspector.
- Light and dark layouts were visually inspected; readable JSON/text and selection are legible in both.
- Final tool-result summaries expose the actual reported error rather than repeating the agent safety wrapper.
- Native accessibility inspection exposes event names, text, representation controls, and navigation controls.
- A preview is saved locally at `Screenshots/phase1-light.png` and excluded from version control because it contains real conversation data.

The desktop automation connection reset during one long sequence of keyboard actions. After reconnecting, the app was still running normally; bounded keyboard checks and the large-content/selection-restoration checks completed. Accessibility automation sometimes could not directly click offscreen/virtualized rows; keyboard navigation and visible scrolling were exercised instead.

## Build and packaging

- `Tools/build.sh` successfully compiles with Swift 6 strict concurrency and optimization, assembles the `.app`, embeds its icon, and locally signs it.
- `codesign --verify --deep --strict` passes for the installed app.
- Info.plist and the generated Xcode project pass plist validation.
- Xcode's build launcher remains blocked by the machine's IDESimulatorFoundation/DVTDownloads mismatch. The direct Swift compiler build is the supported and verified path for this delivery. System development tools were not repaired or reconfigured.
- No third-party packages are required.

## Limits of verification

No claim is made of multi-gigabyte support, live monitoring, comprehensive log-format coverage, full rotation recovery, or long-duration performance. Snapshot/record limits are explicit in the app. Full VoiceOver testing, arbitrary window-size testing, and formal end-to-end event-selection latency measurements have not been completed. The main window and split areas use native resizing controls.

Plain-text multiline framing remains inherently ambiguous when generated content perfectly imitates a native log header. Such output is retained as source evidence, but this format cannot prove those boundaries conclusively.

## Suggested hands-on review

1. Open the application and `server.log` with ⌘O.
2. Review the date/time turn. Select the terminal call, inspect the arguments, and follow View result.
3. Select the longer CelticsBlog execution. Find the initial browser error and compare its readable result with Structured and Source.
4. Scroll through later requests; inspect the final request's full context and use Load more when offered.
5. Switch turns and return. Check selection restoration and the balance between timeline and detail space.
6. Toggle the inspector, resize the dividers, and compare light/dark appearance from View Options.
7. Assess whether the density, hierarchy, typography, navigation, and long-content presentation feel right for regular diagnostic work.

Record desired UX changes before expanding functionality. Do not begin Phase 2 without Peter's separate explicit approval.
