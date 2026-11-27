# Phase 1 verification — 2026-11-20

## Delivered

- Installed native application: `/Users/petervisc/Applications/oMLX Inspector.app`
- Source: `/Users/petervisc/git_root/omlx-inspector`
- Version: 0.1.1 (2), arm64, macOS 27+
- Status: implemented and ready for Peter's hands-on UX review. User acceptance is pending. Phase 2 has not begun.

## Automated verification

19 XCTest cases passed with zero failures, including the optional integration test against the actual existing oMLX server log.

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

The local integration test reconstructed **21 requests, 21 generated outputs, and 15 structured tool calls** across **8 navigation entries** (including historical turns, diagnostics, and auxiliary requests). It loaded every event's evidence successfully. Parsing plus reading all event details took approximately **0.152 seconds** in the final test run. This is not an end-to-end UI latency measurement.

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
