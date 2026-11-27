# oMLX Inspector — Phase 1

A native, local, read-only macOS application for inspecting oMLX inference activity. Phase 1 is ready for hands-on UX evaluation; it does not authorize Phase 2.

## Open the application

Installed application: `/Users/petervisc/Applications/oMLX Inspector.app`

Launch normally from Finder. Choose **Open Log** (⌘O), then select `server.log` in `/Users/petervisc/.omlx/logs`. The picker starts in that folder. Select a turn on the left, an event in the middle, and inspect its content on the right.

- **Readable = Understand.** Requests summarize the model, message/tool counts, retained context, and newly introduced messages and tool results. Other events present text, arguments, or reported results. Known reasoning and safety wrappers are collapsed with an explicit notice; the original remains accessible.
- **Structured = Investigate.** JSON opens in a native expandable outline. Requests open with the messages array expanded, showing each message by index and role; **NEW** marks messages added since an unambiguous preceding inference. Other fields—including tool definitions and generation parameters—remain available. Select any row to read or copy its complete value below the tree. Use disclosure arrows or Left/Right keys to collapse/expand; the divider between tree and value can be resized. Non-JSON generated text keeps its original text representation.
- **Source = Verify.** Shows the exact source record, with its original log header. Line references appear above it.
- **View result / View call** follows an explicitly matching tool-call ID within an inferred conversation.
- **Copy** copies the complete selected representation, including content not yet displayed. Text is also selectable normally.
- Long content is displayed in 80,000-character increments with a visible **Load more** control. Nothing is silently truncated.
- Arrow keys navigate the focused sidebar or timeline. Tab moves keyboard focus. Timeline cards show concise summaries; select a card for its complete content in the Inspector. Technical explanations appear only in the Inspector.
- The inspector toggle (⌥⌘I) frees timeline space. The sidebar also collapses. Both dividers resize.
- **View Options** provides System/Light/Dark appearance and optional carried assistant context.
- **Reopen Snapshot** (⌘R) includes later log activity. There is no live following in Phase 1.

Clicking a timeline card updates the selection and Inspector without scrolling the timeline. Arrow-key navigation and explicit View call / View result actions can reveal their target. Timeline selections are retained during the session. Each event remembers its Structured expanded/collapsed branches and selected field when switching representations, events, or user turns. This state lasts for the current snapshot; reopening the log or restarting the app resets it. Returning to a turn brings its selected event back into view; exact arbitrary scroll offsets and preferences are not persisted across application launches.

## Evidence semantics

Incoming request bodies are the primary structured source. Truncated `Message[n]` diagnostics are not used as message content. Exact history prefixes provide inferred conversation continuity; identical prompts alone never merge executions. Initial historical messages are labeled as context whose original times are unknown.

Scheduler start/output records share explicit IDs. The incoming body does not carry that same ID in the observed format. Only isolated request sequences are associated, and the link is labeled inferred. Ambiguous outputs are kept separately.

Raw Gemma/Qwen tool-call syntax is shown as **Generated tool-call intent**. Structured calls are obtained from later assistant message histories; these supply tool names, arguments, and IDs. Consequently, raw intent and a later structured report may appear as separate events. Call counts count structured observed calls, not every possible raw intention.

Tool results are **agent-reported**, not independent proof of execution timing or success. Error summaries use explicit reported error/success/exit-code fields. A missing result is not classified as failure. Auxiliary requests with the `session_title` response schema receive an inferred title-generation label.

All content is rendered as text. Nothing from a log is executed or fetched. No telemetry, model requests, network features, databases, services, or changes to Hermes/oMLX are included.

## Build

Requirements: Apple Silicon, macOS 27+, and the installed Swift toolchain/macOS SDK. The verified toolchain is Xcode 27.2 / Swift 6.4.2.

```sh
cd /Users/petervisc/git_root/omlx-inspector
./Tools/build.sh
```

Output: `build/oMLX Inspector.app`, locally ad-hoc signed with signature verification. The build uses a command-local `DEVELOPER_DIR`; it does not change the global developer directory. This is a local evaluation build, not a notarized distribution release.

A conventional `oMLX Inspector.xcodeproj` is included. The direct Swift compiler build is the verified path on this Mac because `xcodebuild` currently fails to load `IDESimulatorFoundation` against the installed `DVTDownloads` framework. No system framework repair was attempted. Once the machine's Xcode installation is repaired, the project can be opened and built in Xcode; that path remains unverified here.

`Tools/make_project.py` deterministically regenerates the project. `Tools/make_icon.swift` is the source for the native app icon; the generated ICNS is checked in, so rebuilding the icon is unnecessary.

## Tests

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
INSPECTOR_TEST_LOG=/Users/petervisc/.omlx/logs/server.log \
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

The second command adds read-only integration verification against the chosen local log. Real log content is not copied into the repository. Synthetic fixtures are generated in temporary files and removed by tests.

## Phase 1 limits

- One snapshot at a time; 256 MiB file limit and 16 MiB individual record limit. Exceeding a limit produces an explicit error rather than a partial view.
- Source byte ranges and per-record SHA-256 checks preserve evidence integrity. Replacement, truncation, or changed selected content asks for reopening; appends are ignored until reopening.
- Multiline output boundaries use native log-header syntax. Perfectly imitated headers inside generated output cannot be conclusively distinguished from real records in this plain-text format.
- No comprehensive search, advanced filters, persistent settings, context analytics, automatic anomaly detection, full rotation recovery, export, or multi-gigabyte indexing.
- Complete generated output and reported history can overlap; the app avoids suppressing uncertain duplicates.
- Accessibility labels and native controls are present; full VoiceOver user testing remains outstanding.

See `VERIFICATION.md` for the measured checks and the hands-on acceptance walkthrough. User approval of the look, feel, and interaction model remains outstanding. Do not begin Phase 2 without separate explicit authorization.

## Inspector state refinement (0.1.3)

Structured navigation state is stored separately for each event. Returning to a saved field restores its expanded hierarchy and brings the selection into view. String previews and long-content notices no longer show character counts; field, item, and message counts remain. Complete values and Load more are unchanged.

## Inspector refinement (0.1.2)

Large text values stay out of the outline: rows contain bounded previews, and the selected value has its own scrollable reader. Full values load in 80,000-character increments; **Copy value** always copies the complete selected field. The Inspector’s top **Copy** button still copies the complete representation (the full parsed JSON in Structured). JSON encoded inside a string remains a string, preserving its type and original contents.

Readable summaries use the actual selected request and the existing exact-prefix comparison. When no unambiguous preceding request exists, the summary explicitly says comparison is unavailable and does not mark context as newly introduced. No event reconstruction, source-reading, or timeline behavior changed.

## Timeline refinement (0.1.1)

The selected user turn contains numbered inference cycles. A connected vertical rail links each request to its observed output and subsequent reported tool activity; tool results are further indented. Downward connectors introduce the next inference cycle. This represents the inferred sequence, not independent proof of tool execution or timing.

Request descriptions use actual message-prefix comparisons: the observed tool result(s), new message count, and retained message count. A newly encountered history reports its total context size rather than inventing retention counts. New user messages take precedence over earlier tool results when describing the reason for a new turn. All original event IDs, source references, and raw/structured representations are preserved.
