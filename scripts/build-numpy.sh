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

echo ">> building numpy==${NUMPY_VERSION} from source (march=${MARCH})"
pip wheel --no-binary numpy "numpy==${NUMPY_VERSION}" -w "$OUT"

ls -l "$OUT"/numpy-*.whl
