# Internal public-release preparation

Documentation preparation recorded November 27, 2026, for version 0.3.0 (15). This note and the rest of `Docs` are excluded from the planned public release.

## Documentation changes

- The root [README](../README.md) introduces the utility, source build, navigation, evidence model, privacy, limits, and development checks without identifying local paths or internal-document links.
- The former detailed README is preserved in [Usage and development notes](Usage-and-Development-Notes.md), including internal workflows and historical observations.
- The former root `VERIFICATION.md` is now [Historical verification](VERIFICATION-Historical.md). Its newest entry covers 0.2.7; it is not a verification report for 0.3.0. The separate [Log Records review](Log-Records-Review.md) retains the later review material.

## Anonymity remains unresolved

Documentation cleanup does **not** make this repository anonymous. Existing Git author/committer metadata and earlier README revisions contain identifying information. Removing `Docs` from a future working tree would likewise leave its prior contents in existing history.

The chosen release workflow is to manually copy the intended files into a separate public Git repository and commit them there. Do not copy the existing `.git` directory, `Docs`, local build outputs, screenshots, or caches. New public commits still need a suitable author/committer identity. Review the actual staged public files before publication; excluding `Docs` remains a manual release step.

No history rewrite, author/committer reconfiguration, license selection, publication, or push is part of this documentation task. License choice and public-history preparation remain separate decisions.

## Public test separation and icon cleanup — November 27, 2026

Eight private-log test methods were moved verbatim into extensions under [PrivateLogTests](PrivateLogTests/README.md), outside the SwiftPM test target. Their private identifiers and fixture-specific expectations remain available internally. The public README now describes the synthetic suite without private fixture setup.

All eight PNG representations in the icon were color-converted from the monitor profile to sRGB. They now use standard PNG sRGB tags; incidental EXIF/XMP metadata was removed. Non-PNG icon elements were preserved. The converted preview was visually checked.

Validation: release-mode public XCTest suite passed **81 tests, zero failures, zero skips**, including the opt-in 2 GiB synthetic test (2,148,295,928 bytes). The Python source-discovery test also passed. A scan of public tracked files found no remaining private-log environment variables, audited UUIDs/process ID, audited prompt excerpts, or identifying home-directory paths. Private test bodies were checked against the preceding commit and are unchanged. Icon PNG chunk checksums and sRGB markers were verified. No application logic changed.
