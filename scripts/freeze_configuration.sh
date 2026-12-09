#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

EXPECTED_HASH="${1:?Usage: bash scripts/freeze_configuration.sh EXPECTED_HASH}"
EXPECTED_TREE="a5d96e3cf4d01ff89acd0e2fc2834c0b731ee784"

DATASET_NAME="Dataset502_NasalSegOriginal"
CONFIGURATION="nnUNetPlans_3d_fullres"

echo "=== REPOSITORY VERIFICATION ==="

ACTUAL_HASH="$(git rev-parse HEAD)"
REMOTE_HASH="$(git ls-remote origin refs/heads/main | cut -f1)"

if [[ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]] ||
   [[ "$REMOTE_HASH" != "$EXPECTED_HASH" ]] ||
   [[ "$(git rev-parse HEAD:nnUNet)" != "$EXPECTED_TREE" ]] ||
   [[ -n "$(git status --porcelain)" ]]; then
    echo "FAIL: Repository verification"
    exit 1
fi

echo "PASS: Repository verification"

source /venv/nasalseg_exp00/bin/activate
source scripts/setup_env.sh

PREPROCESSED_DIR="$nnUNet_preprocessed/$DATASET_NAME"
MANIFEST="$PROJECT_ROOT/reports/EXP00/dataset_sha256_manifest.csv"
OUTPUT_DIR="$PROJECT_ROOT/experiments/EXP00"

echo "=== ENVIRONMENT SNAPSHOT VERIFICATION ==="

(
    cd environment/EXP00
    sha256sum -c SHA256SUMS
)

echo "=== SPLIT VERIFICATION ==="

python scripts/verify_splits.py

echo "=== CONFIGURATION VERIFICATION ==="

(
    cd "$PREPROCESSED_DIR"

    sha256sum -c <<'CHECKSUMS'
9d7b950665a98223921274b339770981249fc5b4f3c0281d2b8b1cee6c3076fc  dataset.json
8a94c7a177e680ff4f8b1b794007f90811f99216d9583560732ddab31a5171a2  dataset_fingerprint.json
9b502463d06752b149375de939d0b15fed94d4fa4083017be54b73b08a6fa2ac  nnUNetPlans.json
1fc8892673722adf2959b05802ee48ca232c4465b0ec4ac4c17e45586736cda8  splits_final.json
CHECKSUMS
)

echo "=== DATASET MANIFEST VERIFICATION ==="

test -s "$MANIFEST"
test "$(wc -l < "$MANIFEST")" -eq 261

echo "PASS: Dataset manifest record count"

if [[ -e "$OUTPUT_DIR" ]]; then
    echo "FAIL: Configuration snapshot already exists"
    exit 1
fi

mkdir -p "$PROJECT_ROOT/experiments"

TEMP_DIR="$(mktemp -d "$PROJECT_ROOT/experiments/.EXP00.XXXXXX")"

trap 'rm -rf -- "$TEMP_DIR"' EXIT

echo "=== COPY CONFIGURATION FILES ==="

for file in \
    dataset.json \
    dataset_fingerprint.json \
    nnUNetPlans.json \
    splits_final.json
do
    cp "$PREPROCESSED_DIR/$file" "$TEMP_DIR/"
    cmp "$PREPROCESSED_DIR/$file" "$TEMP_DIR/$file"
done

cp "$MANIFEST" "$TEMP_DIR/"
cmp "$MANIFEST" "$TEMP_DIR/dataset_sha256_manifest.csv"

echo "PASS: Configuration files copied unchanged"

echo "=== PREPROCESSED DATA CHECKSUMS ==="

(
    cd "$PREPROCESSED_DIR"

    find "$CONFIGURATION" gt_segmentations \
        -type f -print0 |
        LC_ALL=C sort -z |
        xargs -0 -r sha256sum

) > "$TEMP_DIR/preprocessed_sha256.txt"

test -s "$TEMP_DIR/preprocessed_sha256.txt"

echo "Preprocessed files recorded:"
wc -l "$TEMP_DIR/preprocessed_sha256.txt"

echo "=== PREPROCESSED CHECKSUM VERIFICATION ==="

(
    cd "$PREPROCESSED_DIR"

    sha256sum -c --quiet \
        "$TEMP_DIR/preprocessed_sha256.txt"
)

echo "PASS: Preprocessed checksum verification"

echo "=== GENERATE SNAPSHOT CHECKSUMS ==="

(
    cd "$TEMP_DIR"

    sha256sum \
        dataset.json \
        dataset_fingerprint.json \
        nnUNetPlans.json \
        splits_final.json \
        dataset_sha256_manifest.csv \
        preprocessed_sha256.txt \
        > SHA256SUMS

    sha256sum -c SHA256SUMS
)

mv -T -- "$TEMP_DIR" "$OUTPUT_DIR"

trap - EXIT

echo "=== SNAPSHOT CONTENTS ==="

ls -lh "$OUTPUT_DIR"

echo "FINAL RESULT: CONFIGURATION FREEZE PASS"
