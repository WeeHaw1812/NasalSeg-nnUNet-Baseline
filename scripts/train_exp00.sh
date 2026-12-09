#!/usr/bin/env bash

set -euo pipefail

# =========================================================
# EXP00 - Original NasalSeg nnU-Net Baseline
# Sequential five-fold training
# =========================================================

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$PROJECT_ROOT"

EXPECTED_HASH="${1:?Usage: bash scripts/train_exp00.sh EXPECTED_HASH}"

EXPECTED_TREE="a5d96e3cf4d01ff89acd0e2fc2834c0b731ee784"

DATASET_ID="502"
DATASET_NAME="Dataset502_NasalSegOriginal"
CONFIGURATION="3d_fullres"
TRAINER="nnUNetTrainer"
PLANS="nnUNetPlans"

SNAPSHOT_DIR="$PROJECT_ROOT/experiments/EXP00"
ENVIRONMENT_DIR="$PROJECT_ROOT/environment/EXP00"

echo "========================================================="
echo "EXP00 - PRE-TRAINING VERIFICATION"
echo "========================================================="

verify_repository() {
    test "$(git rev-parse HEAD)" = "$EXPECTED_HASH"

    test "$(git ls-remote origin refs/heads/main | cut -f1)" \
        = "$EXPECTED_HASH"

    test "$(git rev-parse HEAD:nnUNet)" = "$EXPECTED_TREE"

    test -z "$(git status --porcelain)"

    echo "PASS: Repository verification"
}

echo "=== REPOSITORY VERIFICATION ==="

verify_repository

echo "=== ACTIVATE ENVIRONMENT ==="

source /venv/nasalseg_exp00/bin/activate

source scripts/setup_env.sh

python scripts/verify_setup.py

python -m pip check

PREPROCESSED_DIR="$nnUNet_preprocessed/$DATASET_NAME"

RAW_DIR="$nnUNet_raw/$DATASET_NAME"

RESULTS_DIR="$nnUNet_results/$DATASET_NAME"

MODEL_DIR="$RESULTS_DIR/${TRAINER}__${PLANS}__${CONFIGURATION}"

echo "=== ENVIRONMENT SNAPSHOT INTEGRITY ==="

(
    cd "$ENVIRONMENT_DIR"
    sha256sum -c SHA256SUMS
)

echo "=== INSTALLED PACKAGE VERIFICATION ==="

python - "$ENVIRONMENT_DIR/packages.json" <<'PYTHON'
import json
import subprocess
import sys
from packaging.utils import canonicalize_name

with open(sys.argv[1], encoding="utf-8") as f:
    expected_packages = json.load(f)

actual_packages = json.loads(
    subprocess.check_output(
        [sys.executable, "-m", "pip", "list", "--format=json"],
        text=True,
    )
)

def normalize(packages):
    return {
        canonicalize_name(p["name"]): p["version"]
        for p in packages
    }

expected = normalize(expected_packages)
actual = normalize(actual_packages)

if expected != actual:
    for name in sorted(expected.keys() | actual.keys()):
        if expected.get(name) != actual.get(name):
            print(
                f"MISMATCH: {name} | "
                f"expected={expected.get(name)} | "
                f"actual={actual.get(name)}"
            )
    sys.exit("FAIL: Installed package verification")

print(f"PASS: Installed packages match ({len(actual)} packages)")
PYTHON

echo "=== CONFIGURATION SNAPSHOT INTEGRITY ==="

(
    cd "$SNAPSHOT_DIR"
    sha256sum -c SHA256SUMS
)

echo "=== ACTIVE CONFIGURATION VERIFICATION ==="

verify_configuration() {
    for file in \
        dataset.json \
        dataset_fingerprint.json \
        nnUNetPlans.json \
        splits_final.json
    do
        cmp "$SNAPSHOT_DIR/$file" "$PREPROCESSED_DIR/$file"

        echo "PASS: Active configuration - $file"
    done
}

verify_configuration

echo "=== RAW DATASET VERIFICATION ==="

python scripts/verify_dataset.py --raw-dir "$nnUNet_raw"

cmp \
    "$PROJECT_ROOT/reports/EXP00/dataset_sha256_manifest.csv" \
    "$SNAPSHOT_DIR/dataset_sha256_manifest.csv"

echo "PASS: Raw dataset manifest unchanged"

cmp "$RAW_DIR/dataset.json" "$SNAPSHOT_DIR/dataset.json"

echo "PASS: Raw dataset configuration unchanged"

echo "=== PREPROCESSED DATA VERIFICATION ==="

(
    cd "$PREPROCESSED_DIR"

    sha256sum -c --quiet "$SNAPSHOT_DIR/preprocessed_sha256.txt"
)

test "$(find \
    "$PREPROCESSED_DIR/nnUNetPlans_3d_fullres" \
    "$PREPROCESSED_DIR/gt_segmentations" \
    -type f | wc -l)" -eq 520

echo "PASS: All 520 preprocessed files verified"

echo "=== CROSS-VALIDATION VERIFICATION ==="

python scripts/verify_splits.py

echo "=== TRAINING SAFETY CHECK ==="

if pgrep -af '[n]nUNetv2_train'; then
    echo "FAIL: Active training process detected"
    exit 1
fi

if [[ -e "$RESULTS_DIR" ]]; then
    echo "FAIL: Existing results directory detected"
    exit 1
fi

echo "PASS: Fresh training destination available"

echo "=== GPU STATUS ==="

nvidia-smi

echo "=== DISK SPACE ==="

df -h /workspace

echo "FINAL RESULT: PRE-TRAINING VERIFICATION PASS"

# =========================================================
# Training log initialization
# =========================================================

RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)"

LOG_DIR="$PROJECT_ROOT/reports/EXP00/training/$RUN_ID"

mkdir -p "$LOG_DIR"

exec > >(tee -a "$LOG_DIR/training_master.log") 2>&1

CURRENT_FOLD="not_started"

trap 'echo "FAIL: EXP00 stopped at fold $CURRENT_FOLD, line $LINENO"' ERR

TOTAL_START="$(date +%s)"

echo "========================================================="
echo "EXP00 - OFFICIAL TRAINING"
echo "========================================================="

echo "Run ID: $RUN_ID"
echo "Commit: $EXPECTED_HASH"
echo "Dataset: $DATASET_NAME"
echo "Configuration: $CONFIGURATION"
echo "Trainer: $TRAINER"
echo "Plans: $PLANS"
echo "Start UTC: $(date -u)"

# =========================================================
# Sequential five-fold training
# =========================================================

for fold in 0 1 2 3 4
do
    CURRENT_FOLD="$fold"

    FOLD_DIR="$MODEL_DIR/fold_$fold"

    echo "====================================================="
    echo "START FOLD $fold"
    echo "====================================================="

    verify_repository

    verify_configuration

    test ! -e "$FOLD_DIR"

    FOLD_START="$(date +%s)"

    echo "Fold $fold start UTC: $(date -u)"

    nnUNetv2_train \
        "$DATASET_ID" \
        "$CONFIGURATION" \
        "$fold" \
        -device cuda

    echo "=== FOLD $fold OUTPUT VERIFICATION ==="

    test -s "$FOLD_DIR/checkpoint_final.pth"

    test -s "$FOLD_DIR/checkpoint_best.pth"

    test -s "$FOLD_DIR/validation/summary.json"

    python -m json.tool \
        "$FOLD_DIR/validation/summary.json" > /dev/null

    verify_configuration

    python scripts/verify_splits.py

    FOLD_END="$(date +%s)"

    FOLD_SECONDS="$((FOLD_END - FOLD_START))"

    echo "Fold $fold end UTC: $(date -u)"
    echo "Fold $fold duration: $FOLD_SECONDS seconds"

    echo "$fold,$FOLD_SECONDS" \
        >> "$LOG_DIR/fold_durations.csv"

    echo "FINAL RESULT: FOLD $fold PASS"

done

# =========================================================
# Final verification
# =========================================================

echo "========================================================="
echo "EXP00 - FINAL VERIFICATION"
echo "========================================================="

for fold in 0 1 2 3 4
do
    FOLD_DIR="$MODEL_DIR/fold_$fold"

    test -s "$FOLD_DIR/checkpoint_final.pth"

    test -s "$FOLD_DIR/checkpoint_best.pth"

    test -s "$FOLD_DIR/validation/summary.json"

    echo "PASS: Fold $fold required outputs"
done

verify_repository

verify_configuration

TOTAL_END="$(date +%s)"

TOTAL_SECONDS="$((TOTAL_END - TOTAL_START))"

echo "Total duration: $TOTAL_SECONDS seconds"
echo "End UTC: $(date -u)"
echo "Results directory: $MODEL_DIR"
echo "Master log: $LOG_DIR/training_master.log"

echo "FINAL RESULT: EXP00 TRAINING PASS"
