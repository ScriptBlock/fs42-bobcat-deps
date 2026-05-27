#!/usr/bin/env bash
# Build numpy from source with a btver1 baseline (avoids the SSE4.1 static-init
# instruction the PyPI wheel carries). cp312 to match the target venv.
set -euo pipefail

NUMPY_VERSION="${NUMPY_VERSION:-2.4.6}"
MARCH="${MARCH:-btver1}"
OUT=/work/dist
mkdir -p "$OUT"

python3 -m venv /work/work/npvenv
# shellcheck disable=SC1091
. /work/work/npvenv/bin/activate
pip install -U pip wheel

export CFLAGS="-march=${MARCH} ${CFLAGS:-}"
export CXXFLAGS="-march=${MARCH} ${CXXFLAGS:-}"

# numpy has its OWN SIMD baseline, independent of CFLAGS. In 2.4.x it defaults to
# X86_V2 (SSE4.1/4.2) and the `-Dcpu-baseline=` option will NOT go below V2 (it is
# floored/ignored). The only reliable way to drop the x86-64-v2 requirement for the
# Bobcat is `-Ddisable-optimization=true`, which turns off numpy's SIMD dispatcher
# entirely and builds generic (SSE2) code. The chip has no AVX/SSE4.1 to dispatch to,
# so nothing is lost on this target.
#
# Remove any prior wheel first: `pip wheel` SKIPS building when the target wheel
# already exists in -w, which silently masks rebuilds.
rm -f "$OUT"/numpy-*.whl
echo ">> building numpy==${NUMPY_VERSION} from source (march=${MARCH}, SIMD dispatcher disabled)"
pip wheel --no-binary numpy --no-cache-dir \
    --config-settings=setup-args=-Ddisable-optimization=true \
    "numpy==${NUMPY_VERSION}" -w "$OUT"

ls -l "$OUT"/numpy-*.whl
