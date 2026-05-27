#!/usr/bin/env bash
# Build Qt 6.11.1 qtbase with an AMD Bobcat (btver1) baseline.
# Runs inside the builder container; repo is mounted at /work.
set -euo pipefail

QT_TAG="${QT_TAG:-v6.11.1}"
MARCH="${MARCH:-btver1}"
JOBS="${JOBS:-$(nproc)}"
SRC=/work/work/src/qtbase
BUILD=/work/work/build/qtbase
PREFIX=/work/work/qt6

mkdir -p /work/work/src /work/work/build "$PREFIX"

if [ ! -d "$SRC/.git" ]; then
    echo ">> cloning qtbase $QT_TAG"
    git clone --depth 1 --branch "$QT_TAG" https://github.com/qt/qtbase.git "$SRC"
fi

# btver1 baseline => Qt's mandatory CPU features stay below SSE4.1.
# SIMD-specialised TUs still compile (with their own -msseN) and stay runtime-guarded.
export CFLAGS="-march=${MARCH} ${CFLAGS:-}"
export CXXFLAGS="-march=${MARCH} ${CXXFLAGS:-}"

rm -rf "$BUILD"; mkdir -p "$BUILD"; cd "$BUILD"

echo ">> configuring qtbase (march=${MARCH}) -> ${PREFIX}"
# Use Qt's *vendored* third-party libraries (compiled with our btver1 flags) so the
# resulting Qt libs don't depend on container-only system .so files
# (libdouble-conversion, pcre2, harfbuzz, freetype, png, jpeg, zlib). This keeps the
# standalone wheel self-contained on a minimal target.
"$SRC/configure" \
    -prefix "$PREFIX" \
    -release \
    -opensource -confirm-license \
    -nomake examples -nomake tests \
    -no-warnings-are-errors \
    -xcb \
    -qt-doubleconversion \
    -qt-pcre \
    -qt-harfbuzz \
    -qt-freetype \
    -qt-libpng \
    -qt-libjpeg \
    -qt-zlib \
    -- -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF

echo ">> verifying xcb platform + CPU baseline in configure summary"
# (config.summary lives in the build dir)
grep -iE "xcb|sse|avx|architecture|Build type" config.summary 2>/dev/null || true

echo ">> building qtbase with ${JOBS} jobs"
cmake --build . --parallel "$JOBS"

echo ">> installing qtbase"
cmake --install .

echo ">> qtbase done. qmake/qtpaths:"
ls -l "$PREFIX/bin/qtpaths"* "$PREFIX/bin/qmake"* 2>/dev/null || true
