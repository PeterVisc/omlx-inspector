#!/bin/bash
# Complete local validation. The optional 2 GiB test is enabled with --large.
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p)}"
export PYTHONDONTWRITEBYTECODE=1
case "${1:-}" in
  --large) export INSPECTOR_LARGE_LOG_BYTES="${INSPECTOR_LARGE_LOG_BYTES:-2147483648}" ;;
  '') ;;
  *) echo 'Usage: Tools/validate.sh [--large]' >&2; exit 2 ;;
esac
swift test -c release
python3 Tools/test_source_files.py
python3 Tools/check_format.py
git diff --check
bash Tools/build.sh
