#!/usr/bin/env bash
# Deploy the btver1 wheels to the FieldStation42 thin client and install them.
#
# Auth: either have ssh keys set up, or export SSHPASS=... (and SUDO_PW=... for the
# apt step) and this script will use sshpass if present.
set -euo pipefail

TARGET="${1:-fieldstation@172.16.225.187}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$REPO/dist"
VENV="/home/fieldstation/FieldStation42/env"
REMOTE_TMP="/tmp/fs42-wheels"

SSH=(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)
SCP=(scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)
if [ -n "${SSHPASS:-}" ] && command -v sshpass >/dev/null; then
    SSH=(sshpass -e "${SSH[@]}")
    SCP=(sshpass -e "${SCP[@]}")
fi

echo ">> wheels to deploy:"; ls -1 "$DIST"/numpy-*.whl "$DIST"/shiboken6-6.11.1-*.whl "$DIST"/pyside6-6.11.1-*.whl

"${SSH[@]}" "$TARGET" "rm -rf $REMOTE_TMP && mkdir -p $REMOTE_TMP"
"${SCP[@]}" "$DIST"/numpy-*.whl "$DIST"/shiboken6-6.11.1-*.whl "$DIST"/pyside6-6.11.1-*.whl "$TARGET:$REMOTE_TMP/"

# Runtime system libraries the bundled Qt links against (Ubuntu 24.04 names), plus
# python3-tk for the classic channel guide. Idempotent.
echo ">> installing runtime system libs + python3-tk (sudo on target)"
"${SSH[@]}" "$TARGET" "echo '${SUDO_PW:-}' | sudo -S env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    python3-tk \
    libb2-1 libmd4c0 libicu74 libglib2.0-0 libzstd1 \
    libegl1 libglx0 libopengl0 libgl1 \
    libx11-6 libx11-xcb1 libxkbcommon0 libxkbcommon-x11-0 \
    libfontconfig1 libfreetype6 fonts-dejavu-core \
    libxcb1 libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
    libxcb-randr0 libxcb-render0 libxcb-render-util0 libxcb-shape0 libxcb-shm0 \
    libxcb-sync1 libxcb-xfixes0 libxcb-xinerama0 libxcb-xkb1 libxcb-util1 \
    libsm6 libice6"

# Replace the broken x86-64-v2 packages. The official PySide6 splits into
# PySide6_Essentials/Addons; our single self-built 'pyside6' wheel supplies the
# PySide6 package directly, so remove all of them first to avoid file overlap.
echo ">> swapping in the btver1 wheels"
"${SSH[@]}" "$TARGET" "$VENV/bin/pip uninstall -y PySide6 PySide6_Essentials PySide6_Addons shiboken6 shiboken6_generator numpy || true"
"${SSH[@]}" "$TARGET" "$VENV/bin/pip install --no-deps $REMOTE_TMP/numpy-*.whl $REMOTE_TMP/shiboken6-6.11.1-*.whl $REMOTE_TMP/pyside6-6.11.1-*.whl"

echo ">> sanity import check on the target"
"${SSH[@]}" "$TARGET" "$VENV/bin/python -c 'import numpy, PySide6.QtWidgets; from PySide6.QtCore import qVersion; print(\"OK numpy\", numpy.__version__, \"| Qt\", qVersion())'"
echo ">> done. (Web rendering / QtWebEngine is intentionally absent; FieldStation disables it gracefully.)"
