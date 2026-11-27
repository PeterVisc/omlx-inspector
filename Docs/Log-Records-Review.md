# oMLX Inspector 0.3.0 review

Prepared November 26, 2026. Build 15. The installed application and original checkout are unchanged. The review checkout is `/Users/petervisc/Documents/ChatGPT/Local AI/oMLX-Inspector`. The signed review application is `/tmp/omlx-inspector-review-build/oMLX Inspector.app` and is also included in the review ZIP with all source files and the commit patch. Its clean build directory avoids cloud-file-provider Finder metadata being added to the application bundle after signing.

## Changes

- Two-column **Log Records** mode, with all framed source records, metadata, level/logger filters, paged navigation, full-source search, and **Structured / Source** details.
- **View log record** opens the exact parent record of any execution event; Source's Completion INFO selection opens that separate record. Returning to Executions restores the prior event.
- One unmatched incoming request can be attributed at scheduler admission while older, already-attributed scheduler UUIDs run. Multiple pending arrivals or unknown active UUIDs still prevent attribution. Completion INFO associations retain their existing isolated-lifetime policy.
- Rich repeated histories remain separate inferences within one inferred conversation and do not poison later prefix matching. Bare repeated opening prompts, different origins/models, and changed histories remain separate. Changed histories can provide a qualified comparison candidate, with a visible explanation of continuity decisions.
- Existing monitoring, Clear Display, source verification, and rotation handling extend to raw records. Last-record growth replaces its entry rather than adding duplicate records. Filters preserve/reveal the selected record when it remains eligible; new sources do not select records excluded by the current filters.

## Measured effect on the November 26 log

The same read-only 95.8 MB source was loaded by the original and review core, with the same standalone metrics probe. No inference workload was started.

| Measure | Original 0.2.7 | Review 0.3.0 |
| --- | ---: | ---: |
| Incoming requests | 409 | 409 |
| Requests attributed to scheduler admission | 350 | 395 |
| Generated output records | 396 | 396 |
| Unlinked model outputs | 59 | 14 |
| Associated completion summaries | 327 | 327 |
| Standalone index load | 2.76 s | 3.41 s |
| Standalone process peak resident bytes | 34,537,472 | 80,986,112 |

The additional index retains metadata and short previews for all 53,565 records. Full bodies remain in the source file. These process measurements exclude native UI rendering and are observations of one source/run, not a general performance guarantee. The smaller conversation-group count largely reflects outputs no longer creating separate unlinked-output groups.

`Tools/log_metrics.swift` is compatible with the earlier core as well as this version, allowing the same probe to be compiled against both sets of source files. Compile using `swiftc -O -parse-as-library`, the desired `Sources/InspectorCore/*.swift`, this probe, an explicit macOS SDK/target, and a writable module-cache path. Run the resulting binary with one log path.

## Verification

- Release core suite with November 20 and November 21 real-log checks enabled: **89 discovered, 88 passed, one optional large-file check skipped, zero failures**.
- The optional large-file check was then run separately and passed: **2,148,295,928 bytes, 529,921 records**, roughly **20 seconds** to index. The test also verifies incremental appended-byte reading and source access to the first noise record and final request.
- Regression coverage includes interleaved and ambiguous admissions, reverse output completion order, unchanged conservative completion matching, repeated histories with interleaved streams, independent duplicate openings, rewritten-history comparison, every-record indexing, multiline/unicode source fidelity, growing trailing records, partial headers, Clear Display, generation resets, full-body search, and event/completion navigation to the original source.
- Native app checks passed against both the actual current log and a disposable monitored fixture: exact execution-to-record navigation, restoration of the prior execution selection, complete request JSON in Structured, original record text in Source, INFO filtering, a 33-result full-source search and result navigation, Clear Display followed by four newly appended records, automatic following across rotation, source reopening with filters, and preservation/reveal of a selected record on the last filtered page. The final build is open in Log Records with a real incoming request selected. The original oMLX/Hermes logs and settings are never modified.

## Review

Open the review application and choose **Log Records** in the toolbar. A selected record has complete **Structured / Source** details. Use the level/logger filters or **⌘F** for full-record search. Switch to **Executions**, select a request, output, or tool event, and use **View log record →**. **Return to executions →** restores that execution selection.

The remaining unlinked outputs and unassociated completion summaries are deliberate where attribution remains ambiguous. Shared request IDs in incoming/scheduler/completion records would be needed for fully reliable concurrent correlation. Session IDs would be needed to follow conversation identity through arbitrary history rewrites.
