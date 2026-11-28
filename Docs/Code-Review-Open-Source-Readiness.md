# Code review: open-source readiness

Prepared overnight, 2026-11-27, against commit `b09cf55` ("Document successful GitHub CI validation"). This file lives in `Docs`, which your release plan already keeps out of the public repository.

## Start here (5 minutes)

1. **Nothing is committed.** Every change is in the working tree. `git status` / `git diff` shows all of it; `git checkout -- .` throws it all away. The only new file is this review.
2. **Run the gate on the Mac:** `Tools/validate.sh`. I could not compile the SwiftUI/AppKit target (see "How the changes were verified"), so this is the one check I could not do myself. If it fails, it will almost certainly be in the app target, and the cause is limited to the handful of lines listed under "App target changes".
3. Read the **P0** section below. Those are release blockers, and none of them is a code change I could make for you.
4. Suggested commits, if you keep the changes (they are independent):
   - `Fix four indexing/presentation bugs` – `LogIndex.swift`, `LogReader.swift`, `EvidenceBuilder.swift`, `RequestLifecycle.swift`, `InferenceCompletion.swift`, and the four new tests.
   - `Format all Swift sources with swift-format` – everything else under `Sources`, `Tests`, `Tools/*.swift`.
   - `Add API documentation comments` – comment-only changes.
   - `Regenerate stale Xcode project; check it in validate.sh` – `project.pbxproj`, `Tools/validate.sh`.
   - `Tidy tooling and README` – `Tools/*.py`, `.gitignore`, `README.md`, `Images/*`.

### About Apple's "coding standard"

There is no single Apple style document that works like a Microsoft coding standard. What there is:

- **[Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)**: naming and clarity rules ("clarity at the point of use", argument labels that read as phrases, no needless words). This is the standard reviewers will judge you by. Several P2 items below come from it.
- **swift-format**: Apple's formatter and linter (part of the Swift project, bundled with Xcode 16 and later as `xcrun swift-format`). Your repository already had a `.swift-format` configuration, but only 19 of 38 files followed it. All of them do now.
- **DocC**: Apple's documentation format, written as `///` comments in Markdown. I added these to the public Core API and the main app types.

Overall the code is careful. The evidence model is honest about inference, the test suite is good (93 core tests that exercise real edge cases), and the concurrency is mostly correct. Most criticism will be about **density and organization**: very long view bodies, a nearly 700-line `Workspace` with declarations mixed in among methods, stringly-typed identifiers, and helper names like `string`, `pretty`, and `json`. Those are the P2 items.

---

## Bugs

Confidence means how sure I am that the behavior is real and wrong, not how serious it is. The first six were **reproduced with a test**, and four of them are **fixed** (the regression tests fail on the original code and pass now). Line numbers for fixed bugs refer to the original commit `b09cf55`. Line numbers for open bugs refer to the current working tree.

| # | Bug | Confidence | Severity | Status |
|---|-----|-----------|----------|--------|
| B1 | Xcode project is stale: 3 source files missing | 95% | High for Xcode users | **Fixed** |
| B2 | Quadratic indexing of long multi-line records | 95% | Medium | **Fixed** |
| B3 | Duplicate event IDs when one cleanup record retires several requests | 98% | Medium-low | **Fixed** |
| B4 | Model output ending in ` — body: {…}` is shown as a request payload | 97% | Low-medium | **Fixed** |
| B5 | Leading blank lines make the first unframed record's Source permanently "changed" | 99% | Low | **Fixed** |
| B6 | README screenshots broken, and the two image files were swapped | 100% | Cosmetic, but it is the first thing visitors see | **Fixed** |
| B7 | Cancelling (or failing) a Reindex silently stops monitoring | 85% | Medium | Open |
| B8 | Selection changes load the detail twice | 75% | Low (flicker, wasted work) | Open |
| B9 | ⌘F menu shortcut makes the text views' Find bar unreachable | 70% | Low | Open |
| B10 | `WindowGroup` allows several windows that share one `Workspace` | 50% | Low | Open |
| B11 | Turn durations can be off by an hour across the autumn DST change | 60% | Low | Open |

### B1. Stale Xcode project (fixed)

**Evidence:** Running `python3 Tools/make_project.py` against the committed tree changes `oMLX Inspector.xcodeproj/project.pbxproj`. The committed project has no references to `Sources/InspectorApp/WorkspacePreferences.swift`, `Sources/InspectorCore/LogGrammar.swift`, or `Sources/InspectorCore/RequestPayload.swift`. The Xcode target compiles only the files it lists, so `BrowsingMode`, `LogGrammar`, and `RequestPayload` would be undefined. Anyone who clones the repository and opens the project in Xcode gets a build failure. `Tools/build.sh` and CI don't use the project, so nothing caught it.

**Fix:** regenerated the project. `Tools/validate.sh` now regenerates it and fails if the result differs from what is committed, so this can't come back unnoticed.

### B2. Quadratic indexing of long multi-line records (fixed)

`Sources/InspectorCore/LogIndex.swift`, original lines 140–144:

```swift
} else if var openRecord = current {
    openRecord.body += "\n" + text
    openRecord.source.length += data.count
    openRecord.source.endLine = line
    current = openRecord
```

`if var` binds a **copy**. While both `openRecord` and `current` refer to the body's storage, the append can't happen in place, so Swift copies the entire body accumulated so far, once for every continuation line. A record with *n* lines costs O(n²). Long generated outputs and pretty-printed payloads are exactly the records that get long.

**Evidence (measured before the fix):** 5,000 lines took 0.06 s, 20,000 lines took 0.42 s, and 40,000 lines took 2.2 s, so doubling the lines quintupled the time. After the fix, 40,000 lines take 0.37 s. These timings are from Linux with a slow SHA-256 stand-in, so the absolute numbers are pessimistic, but the curve is the point.

**Fix:** mutate through the optional (`current?.body += …`), which happens in place. Behavior is otherwise identical; `testLongMultilineRecordKeepsCompleteSourceRange` covers it.

### B3. Duplicate event IDs from one cleanup record (fixed)

Original `RequestLifecycle.swift` lines 64–67 call `diagnostic(record, …)` once **for each** request retired by a cleanup record, and `diagnostic` (original `EvidenceBuilder.swift` line 51) always uses `id: "d\(record.source.offset)"`. A record like `Reaped 2 orphaned output collector(s) after disconnect: ['aaa', 'bbb']` therefore produces two events with the same ID.

**Evidence:** reproduced; the event IDs come out as `["m0-0", "r0", "m270-0", "r270", "d740", "d740"]`. `Identifiable` IDs must be unique. SwiftUI `ForEach` behavior with duplicates is undefined, selection can only ever reach the first one, and `DisplayBoundary` silently merges them.

**Fix:** `diagnostic(…)` takes an optional `discriminator`. Cancellation diagnostics now use `d<offset>-<requestID>`. Side effect: a saved selection that pointed at an old cancellation diagnostic won't be restored on the next launch; it falls back to the default selection. Test: `testOneCleanupRecordRetiringSeveralRequestsKeepsEventIDsUnique`.

### B4. Generated output rendered as a request payload (fixed)

Original `LogReader.swift` lines 138–141: `detail(_:snapshot:)` decides that an event is a request by finding ` — body: ` anywhere in the raw record and trying to parse the rest as JSON. It does this for every event kind, including model output. If the generated text ends in ` — body: {…}`, the Readable and Structured tabs show that JSON instead of the model's output. That is plausible for you in particular, because models that are working on this tool, or on oMLX logs, quote log lines.

**Evidence:** reproduced; the readable text came back as `{ "messages" : [ ], "model" : "x" }`.

**Fix:** generated-output events (`evidence.generated`) skip the request path. Test: `testGeneratedOutputContainingRequestSeparatorStaysGeneratedText`.

### B5. Leading blank lines break the first unframed record (fixed)

Original `LogIndex.swift` lines 145–150: a blank line before the first record is added to `recordBytes`, but it isn't part of any record's source range. If unframed text follows, that record's digest covers the blank line *and* the text, while its `SourceRef` covers only the text. `sourceText` then fails the digest check every time.

**Evidence:** reproduced; selecting the record shows "This source record has changed since the snapshot was opened. Reopen the log.", and reopening doesn't help.

**Fix:** blank lines before the first record are skipped explicitly. Test: `testLeadingBlankLinesDoNotInvalidateUnframedRecord`.

### B6. README images (fixed)

The README linked to `Images/Screenshot 2026-11-27 at 1.02.38 PM.png`, which isn't in the repository. The real files are `Images/Executions.png` and `Images/Logs.png`, and they were swapped: `Executions.png` showed the Log Records view, and `Logs.png` showed Executions. I renamed the files to match their content, pointed the README at them, and added alt text.

### B7. Cancelling or failing a Reindex silently stops monitoring (open)

`Sources/InspectorApp/Workspace.swift`:

- line 260: `load(_:)` cancels the current `monitorTask` immediately.
- lines 331–334: `cancel()` cancels the indexing task and sets `loading = false`.
- lines 319–328: the error path sets an alert and `monitorStatus`, but never restarts monitoring.

**Scenario:** with a log open and monitoring on, press ⌘R and then Cancel, or let the reindex fail (for example, the file is briefly unavailable). The previous snapshot stays on screen and the status bar still says "Read-only · Monitoring", but no monitor task exists, so new log activity never appears. Only a successful load restarts it.

**Suggested fix:** keep the previous `LogSession` and restart monitoring on it when the replacement load is cancelled or fails. Alternatively, cancel the old monitor only after the new snapshot has been adopted.

### B8. Detail loaded twice per navigation (open)

`InspectorApp.swift` lines 176–177 run `selectTurn()` / `selectEvent()` whenever `turnID` or `eventID` changes. Most `Workspace` navigation methods, such as `related()` (lines 518–529), `previousRequest()`, `navigate(_:)`, `followLatest()`, and `load`, assign those IDs **and** call `selectEvent()` / `selectTurn()` directly. When SwiftUI delivers the `onChange`, `selectEvent()` runs again: it cancels the first detail task, clears `detail`, shows the spinner, and reads and verifies the record a second time. The same pattern applies to `recordLevel` / `recordLogger`, whose `didSet` fires even when the value doesn't change.

**Suggested fix:** choose one mechanism. The simplest is to drop the two `onChange` handlers and make the setters the only path, for example a single `select(turn:event:)` method. Another option is `didSet` on `eventID` in `Workspace`.

### B9. ⌘F shortcut shadows the Find bar (open)

`InspectorApp.swift` line 29 binds **Search…** to ⌘F, while `NativeText` (line 662) sets `usesFindBar = true`. The menu key equivalent wins, so the find bar for searching *within* a long inspector text can't be opened. Consider ⇧⌘F for the global search, or the standard ⌘F for in-text find and ⌥⌘F for global search.

### B10. Multiple windows share one `Workspace` (open, lower confidence)

`InspectorApp.swift` line 10 uses `WindowGroup`, and the `Workspace` is held once in `App` state. Opening a `.log` from Finder while the app is running (the `Info.plist` declares the document type) can create a second window, and both windows then drive the same state. A single-window `Window` scene, or `.handlesExternalEvents(…)`, would make the intended single-window model explicit. I'm 50% on whether it happens in practice; check it by opening a second log from Finder.

### B11. DST and `elapsed` (open, low)

`EvidenceBuilder.elapsed` (line 540) parses wall-clock timestamps in the local time zone. During the repeated hour at the autumn DST change, the same text maps to one instant, so spans that cross it are off by an hour. The log has no offset to fix this properly. Note it in `Evidence-Model.md`, or parse in UTC so the arithmetic is at least consistent wall-clock arithmetic.

---

## P0 — Before you publish

1. **Add a LICENSE.** Without one, the code is "all rights reserved" and nobody can legally use or contribute to it. I didn't choose a license for you. For a small developer utility, MIT or Apache-2.0 is typical; Apache-2.0 adds an explicit patent grant. Add a `LICENSE` file, a line in the README, and optionally `NSHumanReadableCopyright` in `Resources/Info.plist`.
2. **`Docs` is already on GitHub.** `origin` is `github.com/PeterVisc/omlx-inspector`, and you are only one commit ahead of it, so `Docs/PrivateLogTests` (which says it contains "private request IDs, prompt excerpts") and several `/Users/petervisc/…` paths in `Docs/*.md` are already in that repository's history. Your `Public-Release-Preparation.md` plan of copying files into a fresh repository handles this, provided that this repository stays private. If it is public now, make it private.
3. **Bundle identifier.** `local.omlx.inspector` (in `Info.plist` and `Tools/make_project.py`) is a placeholder. Use reverse-DNS for something you control, for example `io.github.<account>.omlx-inspector`. Changing it later resets users' preferences, so do it before release.
4. **Screenshots show real prompts.** The two README images contain prompt text, tool commands, and conversation titles from your own `server.log`. They look harmless, but confirm that you're comfortable publishing them.

## P1 — Correctness and performance worth doing soon

1. **Fix B7** (monitoring stops after a cancelled or failed reindex).
2. **Compile each regex once.** `LogReader.captures(_:_:)` (`LogReader.swift` line 27) builds a new `NSRegularExpression` on every call, and it is called several times per record: `IndexedLogRecord.init` alone calls it once for every record in the file. Measured: 50,000 calls take 0.25 s compiling each time versus 0.02 s with a precompiled expression, about 12× slower. Store the compiled expression in `LogGrammar.Pattern`:

   ```swift
   struct Pattern: Sendable {
       let id: String
       let logger: String?, level: String?, prefix: String?
       let regex: NSRegularExpression?
       init(id: String, logger: String? = nil, level: String? = nil, prefix: String? = nil, regex: String? = nil) {
           ...
           self.regex = regex.map { try! NSRegularExpression(pattern: $0) }  // constants; covered by LogGrammarTests
       }
   }
   ```

   `NSRegularExpression` is already used as a `static let` (`LogReader.header`), so it is `Sendable` with your SDK.
3. **Live monitoring copies the whole index on every update.** `LogIndex.refresh()` (lines 91–92) copies `next.builder` and `next.records`, then appends the open record. The last record is always still open, because it only closes when the next header arrives, so each refresh copies the full `records` array and the builder's `turns`. That is O(file) work per second while a large log is growing. `Workspace.updateDisplay()` (line 82) then rebuilds `displaySnapshot`, the logger list, and the filtered records on every update. This is fine for a 10 MB log and noticeable for a 2 GB one. Options: keep provisional records out of the main arrays and expose them separately, or only rebuild derived UI state when counts change.
4. **`selectedRecord` is a linear scan** (`Workspace.swift` line 194) that builds an ID string for every record (`IndexedLogRecord.id` is computed as `"l\(offset)"`), and SwiftUI evaluates it many times per render. Store the selection as an offset and use `snapshot.records` binary search, as `record(containing:)` already does. Alternatively, keep an `[String: Int]` index.
5. **Cache the `DateFormatter`** in `EvidenceBuilder.elapsed` (line 541). It is created on every call, and `InspectorTurn.metrics`, which runs during view updates, calls it. A `Date.ParseStrategy` or a `nonisolated(unsafe) static let` formatter both work.
6. ~~**CI runner label.**~~ **Withdrawn (2026-11-28).** This item claimed `xcode-27` is not a GitHub-hosted label. That was wrong: GitHub's Xcode 27 runner image uses exactly the labels `xcode-27` and `xcode-27-xlarge` (generally available since October 2026), and `Docs/CI-Setup.md` had already verified this. The workflow works in any copy of the repository without settings. The one remaining fragility is minor: `DEVELOPER_DIR` names `/Applications/Xcode_27.2.app`, so CI will fail if a future image update removes that exact Xcode version; update the path when that happens.
7. **Platform floor is inconsistent.** `Package.swift` says macOS 15, while `build.sh`, the Xcode project, and `Info.plist` say macOS 27, and the README says 27. Either is defensible, but use one number. If the app really runs on 15, lowering the app target widens your audience. Nothing I saw needs a newer API than macOS 15, but I haven't verified that.

## P2 — Readability and structure (what reviewers will notice)

Listed roughly in order of how much they would improve first impressions.

1. **Split `InspectorWindow`.** `InspectorApp.swift` is 680 lines, and `InspectorWindow` holds the toolbar, sidebar, timeline, turn metrics, inspector, and status bar as computed properties. Give each its own `View` struct, and ideally its own file: `SidebarView`, `TimelineView`, `EventInspectorView`, `StatusBar`, `EventRow`, `NativeText`. The same applies to `LogRecordBrowser`. Small views also re-render less.
2. **Organize `Workspace`.** Stored properties are scattered among methods. For example, `turnID`/`eventID` are declared after `showHistory()`, and `recordID` after `browsingMode`'s `didSet`. Put state first (persisted preferences, source, selection, search, tasks), then derived properties, then actions, separated by `// MARK: -`. Consider extensions in separate files: `Workspace+Monitoring`, `Workspace+Search`, `Workspace+Selection`.
3. **One owner for each side effect.** See B8. Today a selection is applied from `didSet`, from `onChange`, and from explicit calls. Choose one.
4. **Typed identifiers instead of string prefixes.** Event and record IDs are assembled by hand in many places: `"r\(offset)"`, `"m\(offset)-\(i)"`, `"\(eventID)c\(n)"`, `"o…"`, `"d…"`, `"t…"`, `"l…"`, `"unlinked…"`. `followLatest()` even relies on `"r…"` sorting after `"m…"` to break ties. A small `EventID` type with static constructors would make the scheme visible and checkable.
5. **Naming, per the API Design Guidelines:**
   - `LogReader.string(_:)`, `pretty(_:)`, `json(_:)`, `captures(_:_:)` → `displayText(for:)`, `prettyJSON(_:)`, `requestBody(of:)`, `firstMatch(of:in:)`.
   - `InspectorTurn.requests` / `.calls` are `Int`s but read like arrays → `requestCount` / `callCount`. `LogSnapshot` already uses `requestCount`.
   - `Evidence.message` / `.call` are indices → `messageIndex` / `callIndex`.
   - `LogReader.metadata(_:)` returns an unlabeled `(UInt64, UInt64, Date)` → a small `FileIdentity` struct.
   - Local names such as `t`, `s`, `e`, `c` in `Workspace` and `InspectorWindow`.
   - The `@main` type `InspectorApp` has the same name as its module `InspectorApp`. That is a known Swift ambiguity trap (`InspectorApp.Workspace` can fail to resolve). Rename the type to `OMLXInspectorApp`.
6. **`LogReader` is a grab bag.** It is a namespace for file I/O, digest verification, JSON helpers, presentation text, and search, spread across five files through extensions. Splitting by responsibility (`SourceReader`, `JSONText`, `DetailRenderer`, `Search`) makes "where does X live?" obvious.
7. **Magic values.** Examples: preference keys (`"browsingMode"`, `"selectedEvent"`, … 14 of them) belong in one `enum PreferenceKey`. Others: `80000` visible characters (7 occurrences in 4 files), log levels as string literals, timestamp slicing `dropFirst(11).prefix(5)` / `.prefix(8)` (a `LogTimestamp` helper), and `isIssue` testing `summary.hasPrefix("Reported error")`, which couples classification to display text. Store a flag instead.
8. **`SourceRef.digest`** stores `SHA256Digest.description`, which is the text `"SHA256 digest: 3f…"`, while `fingerprint` hex-encodes with `String(format:)` per byte. Store raw bytes (or one consistent hex encoding) in both places. The per-byte `String(format:)` is also slow on hot paths.
9. **Untyped JSON.** `[String: Any]` still runs through `LogReader.detail`, `requestSummary`, `continuationReason`, and `StructuredValue`. `RequestPayload` exists for exactly this; extend it and use it there.
10. **`InspectorError.invalid(String)`** covers every failure. Distinct cases (`.notRegularFile`, `.sourceChanged`, `.sourceUnavailable`, `.unsupportedRequestBody`) are easier to test and to handle.
11. **Repository hygiene for publication.** `Docs` mixes valuable material (`Evidence-Model.md`, `Specification-v1.0.md`) with process notes (handoffs, phase reports, review logs). Publish the first kind, for example `docs/Evidence-Model.md` linked from the README. A short `CONTRIBUTING.md` (build, test, format, regenerate the project) would also help.

## P3 — Nice to have

- **Run the Core tests on Linux in CI.** `InspectorCore` is nearly portable: everything compiled and passed on Linux with only a SHA-256 shim and a no-op `autoreleasepool`. With `#if canImport(CryptoKit)` / `swift-crypto`, an inexpensive Ubuntu job could run the 97 core tests on every PR.
- Generate DocC documentation from the new comments (`swift package generate-documentation` with the DocC plugin).
- Search previews could highlight the match.
- `Tools/make_icon.swift` can't be reproduced without knowing how `AppIcon.icns` was assembled from `icon.png`. Add the `iconutil` step to the script or a comment.

---

## What I changed

### Core bug fixes (verified by tests)

- `LogIndex.swift`: in-place continuation append (B2); skip leading blank lines (B5); use the `LogGrammar.unknownLogger` / `incompleteRecordPrefix` constants instead of duplicate string literals.
- `EvidenceBuilder.swift`, `RequestLifecycle.swift`: unique diagnostic IDs (B3).
- `LogReader.swift`: generated output skips the request-payload path (B4).
- `InferenceCompletion.swift`: replaced `finishReason!` in `label` with `case let reason?`. This isn't a bug, but it removes a force unwrap.
- Four new regression tests in `LogRecordTests`, `CompletionTests`, and `InspectorTests`.

### Formatting

- Ran swift-format 6.4.1 with your `.swift-format` on the 19 files that were outside the "adopted" list: the remaining sources, all tests, and `Tools/*.swift`. Changes are whitespace, line wrapping, removed semicolons, and `let a = x, b = y` split into two lines. A token comparison of every file (ignoring whitespace, semicolons, and comments) shows no other differences.
- Why 6.4.1: it lints your 19 already-adopted files as clean under `--strict` and reformats them to byte-identical output, so it agrees with the formatter in your Xcode 27 toolchain. Swift 6.1's formatter couldn't even read your configuration file.
- `Tools/check_format.py` now lints every Swift file in `Package.swift`, `Sources`, `Tests`, and `Tools`, so the hand-maintained file list is gone. It still accepts `--base`, but ignores it, because the remote tools couldn't write `.github/workflows/ci.yml` (it is a protected path). When convenient, simplify that CI step to:

  ```yaml
  - name: Check whitespace in changed files
    env:
      BASE_SHA: ${{ github.event.pull_request.base.sha || github.event.before }}
    run: |
      if [[ -n "$BASE_SHA" && "$BASE_SHA" != '0000000000000000000000000000000000000000' ]] \
         && git cat-file -e "$BASE_SHA^{commit}" 2>/dev/null; then
        git diff --check "$BASE_SHA" HEAD
      fi
  ```

### Documentation

- `///` DocC comments on the public Core API (`Models`, `LogIndex`, `LogReader`, `LogRecords`, `Search`, `StructuredValue`, `TurnMetrics`, `DisplayBoundary`, `EvidenceBuilder`) and the main app types. `Models.swift` also gained `// MARK: -` sections and blank lines between declarations. The doc comments describe current behavior only and don't promise anything new.
- README: fixed images (B6), removed trailing whitespace, said that search also ignores diacritics (it uses `.diacriticInsensitive`), and added how to reformat and when to regenerate the Xcode project.

### Tooling

- Regenerated `oMLX Inspector.xcodeproj` (B1). `Tools/validate.sh` now fails if the project is stale.
- `Tools/make_project.py` rewritten for readability: named object IDs, a `generate()` function, and no one-letter names. **Its output is byte-identical to the old script's.**
- `Tools/ui_fixture.py` tidied with a usage docstring. It used to crash with `IndexError` when run without arguments; now it prints usage. **Its output is byte-identical** for the sequence initial → append → append → partial → complete → rotate → append.
- `.gitignore`: added `.swiftpm/`, which Xcode creates when it opens `Package.swift`.

### App target changes (not compiled — please run `Tools/validate.sh`)

Besides swift-format output and comments, the only code changes in the app target are three deletions in `Workspace.swift`:

- `private var session: LogSession?` and its single assignment. It was written but never read; the tasks hold the session themselves.
- A redundant `searching = false` in `load(_:)`, which `resetSearchState` already sets two lines earlier.

Every app file passes `swiftc -parse`.

## How the changes were verified

- **Core:** I installed the Swift 6.4.1 Linux toolchain and built `InspectorCore` and its tests with two small shims: a pure-Swift SHA-256 standing in for CryptoKit, and a no-op `autoreleasepool`. Result: **97 tests pass, 1 skipped (the opt-in 2 GiB test), 0 failures, 0 compiler warnings.** That is your 93 tests plus the 4 new ones, and each new test fails against the original code.
- **Formatting:** `swift-format lint --strict` is clean for all 38 Swift files.
- **Python tools:** output compared byte for byte with the originals; `Tools/test_source_files.py` passes.
- **Not verified:** the SwiftUI/AppKit app target and app tests (Linux has neither), app signing, and the large-file test. `Tools/validate.sh --large` on the Mac covers all of these.

## Decisions I made for you

- **No commits, no pushes**, so you can review everything first.
- **No license chosen.** That is a legal decision.
- **Behavior changes are limited to bug fixes.** Performance work beyond the quadratic fix (regex caching, snapshot copying) and all structural refactors are recommendations only. I couldn't compile the app, and those changes deserve your review on the Mac.
- **Swapped the image file names** rather than the README references, so each file's name matches its content.
- **This review lives in `Docs`**, which your release plan excludes, so it won't ship by accident.
