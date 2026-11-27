# oMLX Inspector — Phase 2 handoff

**Prepared:** November 20, 2026  
**For review:** November 21, 2026  
**Delivered:** Version 0.2.0 (7)

Phase 2 is implemented, built, installed, and running. The app is left on the real oMLX log's familiar 15:16:15 Request 2, in Readable. Monitoring is on; automatic following is paused. The original specification and approved timeline/Inspector interaction model remain intact.

**Application:** `/Users/petervisc/Applications/oMLX Inspector.app`  
**Source:** `/Users/petervisc/git_root/omlx-inspector`

## What is new

- **Incremental live monitoring:** reads newly appended bytes while the app is open, with a visible pending state for incomplete records. Completed output extends its existing event instead of creating duplicates.
- **Explicit live following:** Return to Live (⇧⌘L) follows current activity. Scrolling, card selection, historical navigation, search, or filtering pauses following. Incoming records leave historical card positions and selection alone.
- **Full-content search:** ⌘F searches event content, including full requests, tool definitions, arguments/results, IDs, and URLs. Results open the corresponding event.
- **Category filters:** requests, tools/results, model output, errors/warnings, or messages. Source data remains available.
- **Context and execution information:** actual message deltas, changed request fields, scheduler token counts, prompt-token growth, and scheduler elapsed time. Previous request opens the baseline. Possible context resets are explicitly uncertain and never merge conversations.
- **Recovery and preferences:** separate generations for rotated/replaced/truncated logs; historical access to existing rotated files; retry when a source temporarily disappears. Appearance, representation, category, monitoring preference, source, and verified selection survive restart.
- **Larger logs:** streaming evidence index, on-demand content, hashed predecessor lookup, and bounded timeline pages for unusually long individual turns.

## Verification

**40 automated tests passed**, including the actual oMLX log, the specific eight-message Request 2, larger requests with substantial tool definitions/results, recovery scenarios, 3,000 separate conversations, and a source exceeding 2 GiB. The cancellation check was strengthened and rerun successfully afterward.

A separate optimized benchmark processed a **2.15 GB** synthetic log containing **531,733 records and 2,069 turns in 10.23 seconds**, with **20.5 MB peak resident memory** for the indexing process. A subsequent 66-byte append took about 0.0015 seconds. These are measured synthetic indexing results, not a claim about every log shape or the whole GUI's memory footprint.

Native checks covered search-result navigation, category filtering, predecessor navigation, Structured expansion/selected-field retention across representations, preference/selection restoration after relaunch, live append/follow, manual-scroll pause, stationary historical browsing during append, rotation with old Source access, and completing a partial request. Build, plist, and installed signature checks passed.

Hermes, oMLX, their logs, configurations, and existing utilities were not modified. Every write/rotation/truncation test used project-owned disposable fixtures. No source content was transmitted or executed.

## Decisions made independently

1. Monitoring defaults on; following requires an explicit action and always starts paused after relaunch.
2. One-second metadata polling runs only in the app. No background service or database was introduced.
3. Rotation keeps historical browsing in place and offers the current generation separately. Actively following moves to the new generation automatically. Generations are not silently stitched together.
4. Search returns up to 200 matching events and asks for refinement beyond that. Search queries are not saved.
5. Turns exceeding 200 visible events use pages, preserving inference numbering and access to every event. Typical existing interactions retain the continuous timeline you approved.
6. A 64 MiB single-record safety limit remains explicit; exceeding it pauses monitoring. The whole-file 256 MB MVP limit is removed.

## Difficulties resolved

The large-file benchmark revealed that Foundation's temporary file-read buffers accumulated across the scan even though the index retained only offsets and summaries. Scoping the read and parse work together in an autorelease pool reduced peak memory from roughly 2.2 GB to about 20.5 MB. Incremental parsing also needed to preserve the preceding complete event while a new header was only partly written; regression tests now cover that case.

## Items to discuss tomorrow

- Whether the monitoring/following defaults and the new control placement feel natural in real use.
- Whether the context metrics need a more compact visual treatment after you use them diagnostically.
- Whether 200-event pages and the 200-result search cap suit your longer sessions; a virtualized AppKit timeline or persistent search index should be driven by actual usage rather than added speculatively.
- How much cross-rotation continuity you want. Separate generations are deliberate because the logs do not prove all relationships across a gap.
- Phase 3 should include a longer production soak, broader window-size checks, and full keyboard/VoiceOver review. Native accessibility inspection sometimes reports an inconsistent name for the monitoring toolbar toggle, although its visible icon, state, and help text work; this deserves polish.

Deleted or overwritten source cannot be recovered. The index is rebuilt at launch; Structured branch state is kept within the current session. Plain-text output that exactly imitates a native log header remains inherently ambiguous. Arbitrary in-place rewrites away from file boundaries are detected when the selected evidence digest is checked, rather than by rescanning the entire file continuously.

Current build instructions are in the [public README](../README.md). The detailed verification record is now archived in [Historical verification](VERIFICATION-Historical.md); it covers builds through 0.2.7, not current-release verification. Detailed local workflows are preserved in [Usage and development notes](Usage-and-Development-Notes.md).
