# Revised review recommendations

Updated: 2026-11-27

## Implementation status

- Phase 1: completed and committed before this implementation.
- Phases 2–4: completed locally; decisions are recorded in [Review implementation report](Review-Implementation-Report.md).
- Phase 5 local validation: completed, including all 97 core/app tests with no failures or skips, the 2 GiB test, app build/signature checks, formatting, and interactive UI smoke.
- CI: completed. After pushing the updates, Peter confirmed a successful GitHub-hosted CI run (green check) on 2026-11-27; see [CI setup and validation](CI-Setup.md). The 2 GiB test passed locally; a hosted large-file run is not established by the routine push result.

The recommendations below remain the acceptance reference. Implementation details and deviations are documented in the report.

## Phase 1 — Mechanical readability: completed and committed

1. **Decompose `EvidenceBuilder.request(...)`**
   - Extract history matching, message emission, continuation reasoning, metrics, continuity explanation, and checkpoint updates into focused private helpers.
   - Preserve matching rules, mutation order, event IDs, evidence references, and user-visible wording.

2. **Expand dense declarations and switches**
   - Use the shared `.swift-format` configuration.
   - Keep formatting changes distinguishable from renaming and structural refactoring.
   - Require behavior preservation, rather than a literally whitespace-only diff: splitting declarations and removing semicolons legitimately changes tokens.

3. **Replace unclear single-letter locals**
   - Use descriptive names appropriate to each context.
   - Avoid unrelated naming churn.

**Validation completed:** 80 regression tests passed; one optional large-file test skipped. Existing tests were unchanged. Source-discovery tests, app/core typechecking, and strict formatter lint on the four primary files passed. Review found no actionable correctness regressions.

Passing tests provide evidence of behavior preservation; they do not prove equivalence for every possible input.

## Phase 2 — Document and strengthen the inference contract

4. **Document the evidence model**

Create `Docs/Evidence-Model.md`, covering:

- What is observed versus inferred.
- History continuity, replay, branching, and possible-reset rules.
- Scheduler admission and completion association.
- Cancellation, cleanup, and recovery.
- Guard conditions, ambiguity handling, and the code enforcing each rule.

Keep it concise and use it as the reference when reviewing subsequent changes.

5. **Extend inference decision-table tests**

Build on the existing completion, cancellation, and branch-history tests.

Cover combinations of open request count, overlap, active scheduler requests, pending requests, and completion-window state. Include model/token disagreements, missing evidence, and timing boundaries.

For cancellation, verify both immediate results and subsequent behavior:

- Duplicate cleanup remains idempotent.
- Ambiguous completion cannot cause double retirement.
- An overlapping window is not retroactively repaired.
- A later isolated request can recover normal association.

Assert attachment decisions, diagnostic reasons, relevant state changes, and recovery—not merely warning text.

6. **Close focused core-test gaps**

- **`resultSummary` / `resultPayload`:** extend the existing direct wrapped-error test with success, nonzero exit code, error-field precedence, last-stderr-line extraction, malformed wrappers, and non-JSON payloads.
- **`durationValue`:** cover `59.9`, `60.0`, `3599.9`, and `3600`, plus values that round across boundaries, such as `59.96` and `3599.96`.
- **`elapsed`:** test invalid timestamps and negative spans. Preserve its current signed-interval behavior; separately verify that callers reject negative durations where required.

**Acceptance:** new cases pass, existing tests remain green, and documentation agrees with the implemented rules.

## Phase 3 — UI-state hygiene

7. **Replace UI magic strings with appropriate types**

Introduce types for browsing mode, inspector mode, appearance, and record filters.

- Preserve existing persisted string values and defaults.
- Test loading old preferences and handling unknown values.
- Represent logger filtering as `.all` / `.named(String)`, because logger names come from the log.
- Preserve the available choices for each inspector pane; do not accidentally expose unsupported modes.

8. **Extract repeated cancellation and reset operations**

Before consolidating helpers, document the intended transitions for:

- Switching browsing modes.
- Loading or adopting a source generation.
- Clearing the display.
- Showing history.
- Following live activity.
- Changing filters and selections.

Review differences explicitly. For example, `showHistory()` currently clears execution search results but leaves record search results intact; determine the intended behavior before unifying it.

Use small helpers with clear responsibilities. Preserve cancellation safeguards and prevent stale asynchronous results from repopulating cleared state.

9. **Add a minimal repeatable UI smoke test**

Use synthetic fixtures to verify:

- Executions and Log Records render.
- Selection and inspector modes work.
- Clear Display and Show History round-trip correctly.
- Searches and pane switches do not retain inappropriate results.
- Live append and source-generation changes preserve the intended display behavior.

`Tools/ui_fixture.py` generates fixtures; it is not itself a UI test. Add an assertion-capable UI harness where practical, with a documented manual procedure for remaining checks.

## Phase 4 — Log grammar and payload maintainability

10. **Centralize log-format definitions before changing dispatch**

Create `LogGrammar.swift` for supported prefixes, regexes, logger constraints, and any existing level constraints.

- Preserve current match precedence and acceptance behavior.
- Do not introduce stricter level requirements as part of extraction.
- Add canonical, negative, and near-match fixtures.
- Keep fixture expectations independent of the grammar definitions so tests can detect mistakes.

Treat replacing `consume`’s dispatch structure as a separate, optional refactor after extraction is validated.

11. **Introduce selective typed request access**

Evaluate a small typed layer for consumed fields without restricting supported JSON shapes.

- Preserve string, null, array, and object content.
- Preserve unknown fields and original source evidence.
- Keep fingerprinting on the existing sorted-key JSON serialization.
- Do not fingerprint re-encoded Codable output.
- Define fallback behavior explicitly; avoid silently treating malformed fields as valid empty values.

**Acceptance:** continuity tests remain unchanged and green, with additional payload-shape and fingerprint-compatibility coverage.

## Phase 5 — Complete local validation, then CI

12. **Run the full local validation gate before considering the work complete**

CI is postponed, not validation. The final local gate must include:

- Release regression tests, including all newly added cases.
- The opt-in large-file test using the documented size.
- Python source-discovery tests.
- A complete app build using the repository’s app build tooling—not only `swift build`, whose package currently excludes the UI.
- App signature verification where applicable.
- Formatter checks for the agreed scope and `git diff --check`.
- Existing-preference compatibility checks.
- The UI smoke procedure, including live updates, Clear Display / Show History, and source rotation.

Run focused checks during each phase and the complete gate after integration. Record results, skips, and unresolved failures explicitly.

13. **Add CI last**

Once the local workflow is established, automate it in GitHub:

- Per change: release core tests, Python tests, app compilation, and scoped formatting checks.
- Scheduled or manually triggered: the large-file test.
- Automated UI checks where the chosen runner supports them reliably.

Select a macOS/Xcode runner compatible with the app’s deployment target. Document any checks that remain local so a green CI run has a clear meaning.
