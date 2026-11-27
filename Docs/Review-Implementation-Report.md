# Review implementation report

Started 2026-11-27. Implements the remaining work in `Code-Review-Recommendations.md` after Phase 1 was committed. This report records decisions and verification; it is not a claim that unrun checks passed.

## Decisions

- **Inference policy first:** documented observed versus inferred evidence and added decision tables before changing parser structure. Existing behavioral tests were retained unchanged.
- **Typed JSON projection:** chose `RequestPayload` accessors over the original Foundation JSON rather than Codable. This avoids a second decode, preserves heterogeneous content and unknown fields, and leaves sorted-key fingerprint serialization unchanged. Malformed fields retain the exact previous fallback behavior; malformed/empty messages still reject the request.
- **Grammar extraction only:** centralized patterns, prefixes and markers in `LogGrammar`. Stable pattern IDs and independent canonical/negative fixtures cover every pattern. Logger and level constraints match the previous implementation. Retained explicit dispatch order; a generic dispatch engine would add risk without a clear benefit.
- **UI types:** persisted enum raw values match old strings. The record inspector has its own two-case enum; dynamic loggers use `.named(String)`. Invalid preferences fall back safely.
- **Search consistency:** Show History, generation adoption, pane switches and record-filter changes now invalidate both search modes and their provenance. A valid record is selected when restoring history after Clear Display. Cancellation still gates asynchronous publication.
- **Testable app:** added an app executable target and app test target to SwiftPM. The package's existing macOS 15 minimum is retained; the distributed app's existing macOS 27 build target remains unchanged. Production uses standard preferences; tests inject disposable suites. Native pane render tests supplement state assertions.
- **Formatting scope:** formatted touched Swift files and new tests, with an explicit adopted file list in `Tools/check_format.py`; unrelated legacy files remain outside that scope. CI can additionally lint changed files against a base revision.
- **Build portability:** the app build honors `DEVELOPER_DIR` and the host architecture, with an optional `INSPECTOR_BUILD_ARCH` override. Deployment target and app identity are unchanged.
- **GitHub:** during implementation, CLI authentication was available but no remote or matching destination repository was found, so publication was deferred in accordance with the existing clean-release plan. Peter subsequently pushed the updates and confirmed a successful GitHub-hosted CI run on 2026-11-27. That confirmation supersedes the earlier activation deferral.

## Validation

Completed locally on 2026-11-27 with Xcode 27.2 (27B52), Apple Silicon:

| Check | Result |
| --- | --- |
| Release core suite | 93 passed, zero failures/skips; original tests unchanged |
| Release app suite | 4 passed, zero failures/skips |
| Large synthetic log | 2,148,295,928 bytes, 529,921 records; approximately 20 seconds including the checked append path; incremental append read 62 bytes |
| Source-discovery Python test | Passed |
| Strict formatting | Passed for all 19 adopted Swift files |
| Diff whitespace | Passed |
| Complete app build | Passed using `Tools/build.sh` |
| Code signature | `codesign --verify --deep --strict` passed |
| Script syntax | Shell and Python syntax checks passed |
| CI workflow | Actionlint 1.7.12 passed locally; Peter confirmed the GitHub-hosted push run passed on 2026-11-27 |
| Native render review | Executions and Log Records PNGs inspected; content and selected representations rendered |
| Interactive smoke | Command-K, Show History, pane switch, Structured/Source, record search, clear-then-append, live rotation, retained historical generation and Open current log verified |

The interactive smoke used a copied app with a distinct bundle identifier and synthetic fixtures. A copied-bundle signing issue caused by extended attributes was resolved by clearing attributes on that disposable copy and re-signing it. The installed application was not replaced. Both disposable smoke processes were closed after testing.

The complete local gate is reproducible with `Tools/validate.sh --large`; native pane PNGs can be retained with `INSPECTOR_SMOKE_OUTPUT`. Interactive keyboard/menu testing remains separate from automated native rendering. No claim of comprehensive accessibility coverage is made.

## Completion and verification scope

- All required phases of the revised review plan are complete, including the successful hosted CI run reported by Peter. `CI-Setup.md` records configuration and validation scope. The run URL and detailed hosted logs were not supplied or independently inspected; the routine push result does not establish a hosted 2 GiB test run or a successful scheduled invocation.
- Optional generic grammar dispatch was deliberately not implemented: extraction and characterization satisfy the maintenance goal with lower risk.
- The implementation was committed as `eac0e81` at Peter's request. Peter subsequently reported pushing the updates to GitHub; no repository publication action was performed by the implementation agent.
