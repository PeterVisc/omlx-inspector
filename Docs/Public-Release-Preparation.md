# Internal public-release preparation

Documentation preparation recorded November 27, 2026, for version 0.3.0 (15). This note and the rest of `Docs` are excluded from the planned public release.

## Documentation changes

- The root [README](../README.md) introduces the utility, source build, navigation, evidence model, privacy, limits, and development checks without identifying local paths or internal-document links.
- The former detailed README is preserved in [Usage and development notes](Usage-and-Development-Notes.md), including internal workflows and historical observations.
- The former root `VERIFICATION.md` is now [Historical verification](VERIFICATION-Historical.md). Its newest entry covers 0.2.7; it is not a verification report for 0.3.0. The separate [Log Records review](Log-Records-Review.md) retains the later review material.

## Anonymity remains unresolved

Documentation cleanup does **not** make this repository anonymous. Existing Git author/committer metadata and earlier README revisions contain identifying information. Removing `Docs` from a future working tree would likewise leave its prior contents in existing history.

Before an eventual release, decide how to prepare a separate public source/history and review the actual release contents, metadata, artifacts, and any screenshots or logs for identifying information. Excluding `Docs` is a release-packaging intention, not an exclusion implemented by this change. No claim of a complete anonymity audit is made here.

No history rewrite, author/committer reconfiguration, license selection, publication, or push is part of this documentation task. License choice and public-history preparation remain separate decisions.
