# UI smoke validation

## Automated local coverage

Run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test -c release --filter WorkspaceTests` from the repository root. These tests use disposable preference suites and synthetic logs; they do not read private oMLX logs or modify the installed app's preferences.

Coverage includes old preference-plist values and unknown-value fallbacks, selection/detail loading, both record filters, search cancellation on Clear Display and pane changes, Show History restoration, live append, deferred rotation while browsing, and automatic replacement while following. `testNativePanesRenderWithFixture` hosts the actual SwiftUI window content in AppKit and renders both panes. Set `INSPECTOR_SMOKE_OUTPUT` to an absolute scratch directory to retain PNGs for visual review.

## Interactive smoke procedure

Use a disposable app bundle with a distinct bundle identifier when possible. Do not install over the user's existing app solely for verification.

1. Generate a fixture with `python3 Tools/ui_fixture.py initial`, open the printed log path in the test app, and verify Executions contains the synthetic interaction.
2. Select events and switch Readable / Structured / Source. Verify original source remains available.
3. Switch to Log Records; select a record, change level/logger filters, and switch Structured / Source. Return to Executions.
4. Press Command-K. Verify the boundary banner appears and old evidence disappears. Click Show History and verify it returns in both modes.
5. Search for synthetic content. Clear or switch scope while searching; verify old results do not reappear.
6. Clear Display, run `python3 Tools/ui_fixture.py append`, and verify new activity appears while old history remains hidden.
7. Run `python3 Tools/ui_fixture.py rotate` while following; verify the new generation appears. Repeat while browsing history and verify the app offers Open current log instead of replacing the historical view immediately.
8. Close only the disposable test app. Keep synthetic screenshots separate from public project assets.

The automated renderer validates native pane composition, not menu keyboard routing or complete accessibility behavior. Record interactive checks and any environment restrictions in the implementation report.
