#!/usr/bin/env bash
# Build PySide6 + shiboken6 6.11.1 wheels against our btver1 qtbase.
# Only Core/Gui/Widgets are wrapped (overlays + nfo need nothing more).
set -euo pipefail

PYSIDE_TAG="${PYSIDE_TAG:-v6.11.1}"
MARCH="${MARCH:-btver1}"
JOBS="${JOBS:-$(nproc)}"
SRC=/work/work/src/pyside-setup
PREFIX=/work/work/qt6
OUT=/work/dist

mkdir -p "$OUT"

if [ ! -d "$SRC/.git" ]; then
    echo ">> cloning pyside-setup $PYSIDE_TAG"
    git clone --depth 1 --branch "$PYSIDE_TAG" https://github.com/PySide/pyside-setup.git "$SRC"
fi

# Make the standalone packaging tolerant of a qtbase-only build (no Qt Designer
# plugins). Idempotent: only apply if not already applied.
PATCH=/work/patches/0001-standalone-skip-missing-designer-plugins.patch
if [ -f "$PATCH" ] && git -C "$SRC" apply --reverse --check "$PATCH" 2>/dev/null; then
    echo ">> designer-plugins patch already applied"
elif [ -f "$PATCH" ]; then
    echo ">> applying designer-plugins patch"
    git -C "$SRC" apply "$PATCH"
fi

# Make our qtbase visible to the build.
export PATH="$PREFIX/bin:$PATH"
export LD_LIBRARY_PATH="$PREFIX/lib:${LD_LIBRARY_PATH:-}"

# Bobcat baseline for shiboken/pyside C++ (this is what fixes the shiboken SIGILL).
export CFLAGS="-march=${MARCH} ${CFLAGS:-}"
export CXXFLAGS="-march=${MARCH} ${CXXFLAGS:-}"

# System libclang for shiboken's header parser.
LLVM_DIR="$(ls -d /usr/lib/llvm-* 2>/dev/null | sort -V | tail -1)"
export LLVM_INSTALL_DIR="$LLVM_DIR"
export CLANG_INSTALL_DIR="$LLVM_DIR"
echo ">> using libclang at: $LLVM_DIR"

python3 -m venv /work/work/buildvenv
# shellcheck disable=SC1091
. /work/work/buildvenv/bin/activate
pip install -U pip wheel setuptools packaging
[ -f "$SRC/requirements.txt" ] && pip install -r "$SRC/requirements.txt" || true

cd "$SRC"
echo ">> building PySide6 wheels (march=${MARCH}, subset Core,Gui,Widgets)"
python setup.py bdist_wheel \
    --qtpaths="$PREFIX/bin/qtpaths" \
    --module-subset=Core,Gui,Widgets \
    --parallel="$JOBS" \
    --standalone \
    --no-qt-tools \
    --ignore-git \
    --skip-docs

echo ">> collecting wheels"
find "$SRC/dist" -name '*.whl' -print -exec cp {} "$OUT/" \;
ls -l "$OUT"/*.whl
