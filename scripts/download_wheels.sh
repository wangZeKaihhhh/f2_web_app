#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WHEELS_DIR="$ROOT_DIR/app/server/wheels"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT
cd "$ROOT_DIR/backend"

# Resolve Linux markers on the target interpreter, including when building on macOS.
python3 -m venv "$TMP_DIR/build"
"$TMP_DIR/build/bin/python" -m pip install --quiet --upgrade pip uv
mkdir -p "$TMP_DIR/wheels"
for arch in x86_64 aarch64; do
  "$TMP_DIR/build/bin/uv" pip compile requirements.txt --python-version 3.12 \
    --python-platform "${arch}-manylinux_2_28" --only-binary :all: \
    --strip-markers --no-annotate --no-header -o "$TMP_DIR/resolved.txt"

  platforms=(--platform "manylinux2014_$arch")
  for (( minor=28; minor>=5; minor-- )); do
    platforms+=(--platform "manylinux_2_${minor}_$arch")
  done
  "$TMP_DIR/build/bin/python" -m pip download --dest "$TMP_DIR/wheels" \
    "${platforms[@]}" --python-version 312 --implementation cp --abi cp312 \
    --only-binary=:all: --no-deps --find-links vendor -r "$TMP_DIR/resolved.txt"
done

mkdir -p "$WHEELS_DIR"
find "$WHEELS_DIR" -type f -delete
cp "$TMP_DIR/wheels/"*.whl "$WHEELS_DIR/"
