#!/usr/bin/env bash
# Deploy the btver1 wheels to the FieldStation42 thin client and install them.
#
# Auth: either have ssh keys set up, or export SSHPASS=... and this script will
# use sshpass if present.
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

echo ">> wheels to deploy:"; ls -1 "$DIST"/*.whl

"${SSH[@]}" "$TARGET" "rm -rf $REMOTE_TMP && mkdir -p $REMOTE_TMP"
"${SCP[@]}" "$DIST"/*.whl "$TARGET:$REMOTE_TMP/"

echo ">> ensuring python3-tk (classic guide) is present"
"${SSH[@]}" "$TARGET" "echo '${SUDO_PW:-}' | sudo -S apt-get install -y python3-tk" || \
    echo "   (install python3-tk manually if this failed)"

echo ">> installing wheels into the FieldStation42 venv"
"${SSH[@]}" "$TARGET" "$VENV/bin/pip install --force-reinstall --no-deps $REMOTE_TMP/*.whl"

echo ">> sanity import check on the target"
"${SSH[@]}" "$TARGET" "$VENV/bin/python3 -c 'import numpy, PySide6.QtWidgets; print(\"OK\", numpy.__version__)'"
