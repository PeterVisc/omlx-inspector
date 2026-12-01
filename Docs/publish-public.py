#!/usr/bin/env python3
"""Mirror the publishable part of this private repository into the public one.

Usage:
    python3 Docs/publish-public.py <public-dir>            # preview only (default)
    python3 Docs/publish-public.py <public-dir> --apply    # make the changes
    
If <public-dir> is not specified, uses /Users/petervisc/git_root_public/omlx-inspector

Safety properties:
- Only paths on the PUBLISH allowlist are copied. Anything new elsewhere (Docs, scratch
  files, screenshots) is never published unless you add it to the list.
- Files come from the last commit (HEAD), never the working tree, so uncommitted or
  untracked files cannot leak. Git history is never copied.
- Every exported file is scanned for PRIVATE_MARKERS; any hit stops the run.
- <public-dir> must be a git working tree with no uncommitted changes, so the result can be
  reviewed with `git diff` there. Its .git directory is never touched.
- Files under <public-dir> that are not in the export are deleted, so removals and renames
  carry over. Point <public-dir> at the folder that should mirror this project exactly.
- Nothing is committed or pushed. Review the result in the public repository and commit
  it there yourself, under the public identity.

This script lives in Docs, which is private: its marker list names private details.
"""
import argparse
import io
import os
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Paths to publish, relative to the repository root. Directories include everything tracked
# beneath them.
PUBLISH = [
    '.github',
    '.gitignore',
    '.swift-format',
    'CONTRIBUTING.md',
    'EVIDENCE.md',
    'Images',
    'LICENSE',
    'Package.swift',
    'README.md',
    'Resources',
    'Sources',
    'Tests',
    'Tools',
    'oMLX Inspector.xcodeproj',
]

# Case-insensitive text that must never appear in a published file, including binaries.
PRIVATE_MARKERS = [
    '/Users/',
    'petervisc',
    'Peter Visc',
    'osr.com',
    'INSPECTOR_TEST_LOG',
    'INSPECTOR_COMPLETION_LOG',
    'PrivateLogs',
]


def git(*args: str, cwd: Path = ROOT) -> str:
    return subprocess.run(['git', *args], cwd=cwd, check=True, capture_output=True, text=True).stdout


def export_head() -> dict[str, tuple[bytes, int]]:
    """The allowlisted files at HEAD, as {path: (contents, mode)}."""
    present = set(git('ls-tree', '--name-only', 'HEAD').split('\n'))
    missing = [path for path in PUBLISH if path not in present]
    if missing:
        print('Note: not in HEAD, so not published: ' + ', '.join(missing) + '\n')
    paths = [path for path in PUBLISH if path in present]
    archive = subprocess.run(
        ['git', 'archive', '--format=tar', 'HEAD', '--', *paths], cwd=ROOT, check=True, capture_output=True
    ).stdout
    files = {}
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        for member in tar.getmembers():
            if member.isfile():
                files[member.name] = (tar.extractfile(member).read(), member.mode & 0o777)
    return files


def scan(files: dict[str, tuple[bytes, int]]) -> list[str]:
    hits = []
    for path, (data, _) in sorted(files.items()):
        lowered = data.lower()
        for marker in PRIVATE_MARKERS:
            if marker.lower().encode() in lowered or marker.lower() in path.lower():
                hits.append(f'{path}: contains "{marker}"')
    return hits


def current_files(destination: Path) -> set[str]:
    found = set()
    for directory, subdirectories, names in os.walk(destination):
        subdirectories[:] = [name for name in subdirectories if name != '.git']
        for name in names:
            found.add(str((Path(directory) / name).relative_to(destination)))
    return found


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)

    DEFAULT_DEST = Path('/Users/petervisc/git_root_public/omlx-inspector')

    parser.add_argument(
        'destination',
        type=Path,
        nargs='?',
        default=DEFAULT_DEST,
        help=f'the public repository folder to mirror into (default: {DEFAULT_DEST})'
    )
    parser.add_argument('--apply', action='store_true', help='make the changes (default: preview only)')

    options = parser.parse_args()
    destination = options.destination.expanduser().resolve()

    if destination == DEFAULT_DEST.expanduser().resolve():
        print(f"Using default destination: {destination}")



    if destination == ROOT or ROOT in destination.parents:
        sys.exit('The destination must be outside this repository.')
    try:
        git('rev-parse', '--show-toplevel', cwd=destination)
    except (subprocess.CalledProcessError, FileNotFoundError, NotADirectoryError):
        sys.exit(f'{destination} is not inside a git working tree.')
    if git('status', '--porcelain', '--', '.', cwd=destination).strip():
        sys.exit(f'{destination} has uncommitted changes. Commit or discard them first, so this run can be reviewed.')
    if git('status', '--porcelain', '--', *PUBLISH).strip():
        print('Note: this repository has uncommitted changes in published paths. Only HEAD is published.\n')

    files = export_head()
    hits = scan(files)
    if hits:
        print('Stopped: private markers found in files that would be published:')
        print('\n'.join(f'  {hit}' for hit in hits))
        sys.exit(1)

    existing = current_files(destination)
    added, changed, removed = [], [], sorted(existing - files.keys())
    for path, (data, mode) in sorted(files.items()):
        target = destination / path
        if path not in existing:
            added.append(path)
        elif target.read_bytes() != data or (target.stat().st_mode & 0o111) != (mode & 0o111):
            changed.append(path)

    head = git('log', '-1', '--format=%h %s').strip()
    print(f'Publishing {len(files)} files from {head}')
    for label, paths in [('Add', added), ('Update', changed), ('Delete', removed)]:
        for path in paths:
            print(f'  {label:6} {path}')
    if not (added or changed or removed):
        print('  Nothing to change: the public copy already matches.')
        return
    if not options.apply:
        print('\nPreview only. Run again with --apply to make these changes.')
        return

    for path in added + changed:
        data, mode = files[path]
        target = destination / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        target.chmod(0o755 if mode & 0o111 else 0o644)
    for path in removed:
        (destination / path).unlink()
    for directory, subdirectories, names in os.walk(destination, topdown=False):
        if '.git' not in Path(directory).relative_to(destination).parts and Path(directory) != destination:
            if not os.listdir(directory):
                os.rmdir(directory)

    print(f'\nDone. Review and commit in the public repository:\n  cd "{destination}"\n  git status\n  git diff')


if __name__ == '__main__':
    main()
