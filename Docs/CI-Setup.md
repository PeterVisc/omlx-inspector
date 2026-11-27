# CI setup and remaining activation

Prepared 2026-11-27, after the complete local gate passed.

## What is ready

`.github/workflows/ci.yml` runs `Tools/validate.sh` for pushes and pull requests. A Monday 08:23 UTC schedule and the manual `large_file` input enable the 2 GiB test. The routine gate runs core/app tests, source discovery, adopted formatter scope, whitespace checks, and a signed app build. Pull requests and ordinary pushes additionally lint changed Swift files and check committed whitespace against the available base revision. Initial pushes and schedule/manual runs use the adopted scope when there is no comparison base.

The workflow uses read-only repository permissions, does not persist checkout credentials, pins official actions to verified commits, and retains only synthetic test logs/screenshots for seven days. No app publication, release upload, secrets, or private logs are required.

The default runner is `xcode-27`; repository variable `INSPECTOR_CI_RUNNER` can override it when a compatible replacement is needed. Xcode is explicitly selected at `/Applications/Xcode_27.2.app/Contents/Developer`, matching local validation. GitHub's [runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) lists `xcode-27`, and its [image manifest](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) lists Xcode 27.2 (27B52). Recheck these when updating the workflow. The label is newer than actionlint 1.7.12's static catalog; the configurable runner expression is validated syntactically, with the default label independently verified against GitHub's documentation.

Official action pins were resolved from `actions/checkout` v7.0.1 and `actions/upload-artifact` v7.0.2. Their [checkout inputs](https://github.com/actions/checkout/blob/v7.0.1/action.yml) and [artifact inputs](https://github.com/actions/upload-artifact/blob/v7.0.2/action.yml) were checked. Actionlint 1.7.12 passes this workflow locally. Hosted execution has not occurred.

## Why activation is deferred

GitHub CLI authentication is working with repository/workflow access. However, this checkout has no remote, and no matching oMLX Inspector repository was found among the authenticated account's listed repositories. The existing release plan calls for copying approved public files into a separate repository, excluding internal Docs and existing history. Creating/publishing a different repository solely to exercise CI would bypass that release decision.

## Activation steps

1. Identify or create the intended release repository using the agreed clean-copy process; do not push this internal checkout's history.
2. Include `.github/workflows/ci.yml`, `.swift-format`, `Package.swift`, `Sources`, `Tests`, `Tools`, and the existing required app resources in that release copy. Keep internal Docs and private-log extensions out.
3. Push the reviewed release copy. Enable Actions if the repository's policy requires it.
4. Run the manual workflow with `large_file` enabled. Inspect results and screenshots before making the validation job a required branch-protection check.
5. Confirm the weekly schedule is on the repository's default branch. Hosted permission/billing policies and branch protection remain repository-owner settings, not locally validated behavior.

No GitHub repository, remote, release, or branch protection was created or modified during this implementation.
