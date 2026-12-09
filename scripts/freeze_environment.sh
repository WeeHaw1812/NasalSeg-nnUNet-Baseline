#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

EXPECTED_HASH="${1:?Usage: bash scripts/freeze_environment.sh EXPECTED_HASH}"

ACTUAL_HASH="$(git rev-parse HEAD)"
REMOTE_HASH="$(git ls-remote origin refs/heads/main | cut -f1)"

echo "=== COMMIT VERIFICATION ==="

if [[ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]] ||
   [[ "$REMOTE_HASH" != "$EXPECTED_HASH" ]] ||
   [[ -n "$(git status --porcelain)" ]]; then
    echo "FAIL: Commit mismatch or dirty working tree"
    exit 1
fi

echo "PASS: Commit verified"

source /venv/nasalseg_exp00/bin/activate
source scripts/setup_env.sh

python scripts/verify_setup.py
python -m pip check

FINAL_DIR="$PROJECT_ROOT/environment/EXP00"

if [[ -e "$FINAL_DIR" ]]; then
    echo "FAIL: Environment snapshot already exists"
    exit 1
fi

mkdir -p "$(dirname "$FINAL_DIR")"

OUTPUT_DIR="$(mktemp -d "${FINAL_DIR}.tmp.XXXXXX")"

trap 'rm -rf -- "$OUTPUT_DIR"' EXIT

echo "=== FREEZING PACKAGES ==="

python -m pip freeze --all \
    > "$OUTPUT_DIR/pip-freeze.txt"

grep -v '^-e ' "$OUTPUT_DIR/pip-freeze.txt" \
    > "$OUTPUT_DIR/requirements.txt"

python -m pip list --format=json \
    > "$OUTPUT_DIR/packages.json"

echo "=== RECORDING SYSTEM INFORMATION ==="

{
    echo "Snapshot UTC: $(date -u)"
    echo "=== OS ==="
    cat /etc/os-release

    echo "=== KERNEL ==="
    uname -a

    echo "=== PYTHON ==="
    python --version
    which python
    python -m pip --version

    echo "=== PYTORCH ==="
    python -c "import torch; print('PyTorch:', torch.__version__); print('CUDA:', torch.version.cuda); print('cuDNN:', torch.backends.cudnn.version()); print('GPU:', torch.cuda.get_device_name(0))"

    echo "=== CUDA TOOLKIT ==="
    nvcc --version

    echo "=== GPU ==="
    nvidia-smi

    echo "=== CPU ==="
    lscpu

    echo "=== RAM ==="
    free -h

    echo "=== STORAGE ==="
    df -h /workspace

    echo "=== RUNTIME VARIABLES ==="
    env | grep -E '^(nnUNet_|CUDA_VISIBLE_DEVICES=|CUDA_DEVICE_ORDER=|PYTORCH_CUDA_ALLOC_CONF=|PYTORCH_ALLOC_CONF=|OMP_NUM_THREADS=|MKL_NUM_THREADS=|PYTHONHASHSEED=|CUBLAS_WORKSPACE_CONFIG=)' | sort

} > "$OUTPUT_DIR/system-info.txt"

echo "=== RECORDING SOURCE INFORMATION ==="

{
    echo "Repository commit: $ACTUAL_HASH"
    echo "GitHub commit: $REMOTE_HASH"
    echo "nnU-Net source tree: $(git rev-parse HEAD:nnUNet)"

    python -c "import nnunetv2; from importlib.metadata import version; print('nnU-Net version:', version('nnunetv2')); print('Source:', nnunetv2.__file__)"

    echo "=== EDITABLE PACKAGES ==="
    python -m pip list --editable

    echo "=== DEPENDENCY CHECK ==="
    python -m pip check

} > "$OUTPUT_DIR/source-info.txt"

echo "=== GENERATING CHECKSUMS ==="

(
    cd "$OUTPUT_DIR"

    sha256sum \
        pip-freeze.txt \
        requirements.txt \
        packages.json \
        system-info.txt \
        source-info.txt \
        > SHA256SUMS

    sha256sum -c SHA256SUMS
)

echo "=== SNAPSHOT SUMMARY ==="

wc -l "$OUTPUT_DIR/pip-freeze.txt"
wc -l "$OUTPUT_DIR/requirements.txt"

mv -T -- "$OUTPUT_DIR" "$FINAL_DIR"

trap - EXIT

ls -lh "$FINAL_DIR"

echo "FINAL RESULT: ENVIRONMENT FREEZE PASS"
