# Private-log regression tests

These eight tests were moved out of the public test target on November 27, 2026. They retain their original test bodies, including private request IDs, prompt excerpts, timestamps, and expected metrics. Do not include this directory in the public release.

The files extend test classes in `Tests/InspectorCoreTests` and reuse their helpers. SwiftPM does not discover this directory as part of the normal test target. For private verification, copy these `*+PrivateLogs.swift` files into `Tests/InspectorCoreTests` in a disposable local checkout, then run `swift test -c release` with `INSPECTOR_TEST_LOG` and `INSPECTOR_COMPLETION_LOG` pointing to the original matching fixtures. These checks require the specific historical logs; arbitrary logs will not satisfy their assertions. Keep the copied files out of release staging and remove them after private verification.

The public suite retains the synthetic coverage and the opt-in synthetic large-file check. No private log files are stored here.
