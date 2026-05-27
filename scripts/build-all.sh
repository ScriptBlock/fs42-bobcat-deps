#!/usr/bin/env bash
# Orchestrates the three builds inside the builder container. Repo mounted at /work.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==================== qtbase ===================="; time bash "$HERE/build-qtbase.sh"
echo "==================== pyside  ===================="; time bash "$HERE/build-pyside.sh"
echo "==================== numpy   ===================="; time bash "$HERE/build-numpy.sh"

echo
echo "All builds complete. Wheels in dist/:"
ls -l /work/dist/*.whl
