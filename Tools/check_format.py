#!/usr/bin/env python3
"""Lint the adopted formatting scope without rewriting files.

Legacy files outside this list can be migrated separately. New Swift files must
be formatted; explicit --base additionally lints changed Swift files in CI.
"""
import argparse
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ADOPTED = [
    'Package.swift',
    'Sources/InspectorCore/EvidenceBuilder.swift',
    'Sources/InspectorCore/LogReader.swift',
    'Sources/InspectorCore/LogIndex.swift',
    'Sources/InspectorCore/Models.swift',
    'Sources/InspectorCore/LogGrammar.swift',
    'Sources/InspectorCore/RequestPayload.swift',
    'Sources/InspectorCore/InferenceCompletion.swift',
    'Sources/InspectorCore/RequestLifecycle.swift',
    'Sources/InspectorCore/LogRecords.swift',
    'Sources/InspectorApp/Workspace.swift',
    'Sources/InspectorApp/WorkspacePreferences.swift',
    'Sources/InspectorApp/InspectorApp.swift',
    'Sources/InspectorApp/LogRecordsView.swift',
    'Tests/InspectorCoreTests/CoreBoundaryTests.swift',
    'Tests/InspectorCoreTests/InferenceDecisionTests.swift',
    'Tests/InspectorCoreTests/LogGrammarTests.swift',
    'Tests/InspectorCoreTests/RequestPayloadTests.swift',
    'Tests/InspectorAppTests/WorkspaceTests.swift',
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base', help='Git revision to compare with HEAD')
    args = parser.parse_args()
    files = set(ADOPTED)
    if args.base:
        changed = subprocess.check_output(['git', 'diff', '--name-only', '--diff-filter=ACMR', '-z', args.base, 'HEAD'], cwd=ROOT)
        files.update(p.decode() for p in changed.split(b'\0') if p.endswith(b'.swift'))
    untracked = subprocess.check_output(['git', 'ls-files', '--others', '--exclude-standard', '-z'], cwd=ROOT)
    files.update(p.decode() for p in untracked.split(b'\0') if p.endswith(b'.swift'))
    paths = sorted(str(ROOT / p) for p in files if (ROOT / p).is_file())
    subprocess.run(['xcrun', 'swift-format', 'lint', '--strict', *paths], cwd=ROOT, check=True)
    print(f'Formatting passed for {len(paths)} Swift files.')


if __name__ == '__main__':
    main()
