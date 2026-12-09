#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DATASET_DIR="$PROJECT_ROOT/dataset"
ZIP_PATH="$DATASET_DIR/NasalSeg.zip"
TEMP_PATH="$DATASET_DIR/NasalSeg.zip.part"

FILE_ID="1N2Q8o-lUe34h-xCUsUer9q-RdJuFI-p4"
EXPECTED_MD5="ba83df47974d907798542101fa43ac7d"

echo "=== EXP00 ORIGINAL DATASET DOWNLOAD ==="
echo "Project: $PROJECT_ROOT"
echo "Destination: $ZIP_PATH"

mkdir -p "$DATASET_DIR"

verify_checksum() {
    local file="$1"
    local actual_md5

    actual_md5="$(md5sum "$file" | awk '{print $1}')"

    echo "Expected: $EXPECTED_MD5"
    echo "Actual:   $actual_md5"

    if [ "$actual_md5" != "$EXPECTED_MD5" ]; then
        echo "FAIL: MD5 checksum mismatch"
        return 1
    fi

    echo "PASS: Original dataset checksum"
}

if [ -f "$ZIP_PATH" ]; then
    echo "Dataset ZIP already exists"
    verify_checksum "$ZIP_PATH"
    echo "FINAL RESULT: DATASET DOWNLOAD PASS"
    exit 0
fi

if ! python -c "import gdown" 2>/dev/null; then
    echo "FAIL: gdown is not installed"
    exit 1
fi

trap 'rm -f "$TEMP_PATH"' EXIT

echo "=== DOWNLOAD FROM GOOGLE DRIVE ==="

python -m gdown \
    "https://drive.google.com/uc?id=$FILE_ID" \
    -O "$TEMP_PATH"

echo "=== VERIFY DOWNLOADED FILE ==="

verify_checksum "$TEMP_PATH"

mv "$TEMP_PATH" "$ZIP_PATH"

echo "=== FINAL DATASET FILE ==="
ls -lh "$ZIP_PATH"

echo "FINAL RESULT: DATASET DOWNLOAD PASS"
