# CI setup and validation

Prepared and updated 2026-11-27, after the complete local gate passed and Peter confirmed a successful GitHub-hosted CI run.

## Workflow configuration

`.github/workflows/ci.yml` runs `Tools/validate.sh` for pushes and pull requests. A Monday 08:23 UTC schedule and the manual `large_file` input enable the 2 GiB test. The routine gate runs core/app tests, source discovery, adopted formatter scope, whitespace checks, and a signed app build. Pull requests and ordinary pushes additionally lint changed Swift files and check committed whitespace against the available base revision. Initial pushes and schedule/manual runs use the adopted scope when there is no comparison base.

The workflow uses read-only repository permissions, does not persist checkout credentials, pins official actions to verified commits, and retains only synthetic test logs/screenshots for seven days. No app publication, release upload, secrets, or private logs are required.

The default runner is `xcode-27`; repository variable `INSPECTOR_CI_RUNNER` can override it when a compatible replacement is needed. Xcode is explicitly selected at `/Applications/Xcode_27.2.app/Contents/Developer`, matching local validation. GitHub's [runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) lists `xcode-27`, and its [image manifest](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) lists Xcode 27.2 (27B52). Recheck these when updating the workflow. The label is newer than actionlint 1.7.12's static catalog; the configurable runner expression is validated syntactically, with the default label independently verified against GitHub's documentation.

Official action pins were resolved from `actions/checkout` v7.0.1 and `actions/upload-artifact` v7.0.2. Their [checkout inputs](https://github.com/actions/checkout/blob/v7.0.1/action.yml) and [artifact inputs](https://github.com/actions/upload-artifact/blob/v7.0.2/action.yml) were checked. Actionlint 1.7.12 passes this workflow locally. Peter subsequently confirmed that the workflow ran after his push and completed successfully (green check) on 2026-11-27.

## Hosted validation status

Activation is complete: Peter reported pushing the updates, observing CI start automatically, and receiving a green check on 2026-11-27. This is user-confirmed hosted success; the run URL and detailed logs were not supplied or independently inspected for this report.

The successful routine push run complements the full local validation: 97 tests passed locally with no failures or skips, including the 2 GiB test, followed by source-discovery, formatting, app build/signature, and UI smoke checks. The push workflow normally skips the opt-in large-file test. Its success therefore does not establish a hosted large-file or scheduled run.

## Optional follow-up and maintenance

- Run the manual workflow with `large_file` enabled to verify that path on the hosted runner; the same test has already passed locally.
- Observe the first weekly invocation to confirm scheduling in the destination repository.
- If desired, make the validation job a required branch-protection check after reviewing hosted results and screenshots. Branch protection is not required to complete this review plan.
- Recheck runner availability and action versions when maintaining CI.

## Historical setup context

During implementation, this checkout had no configured remote and no matching destination repository was found in the authenticated account's repository list. Publication was deferred to preserve the existing separate clean-release plan. Peter's subsequent push and successful run supersede that activation deferral. No GitHub repository, remote, release, or branch protection was created or modified by the implementation agent.
