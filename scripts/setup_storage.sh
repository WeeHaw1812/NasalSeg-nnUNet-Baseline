#!/usr/bin/env bash

set -euo pipefail

WORKSPACE="${1:-/workspace}"

echo "=== CREATE NNUNET STORAGE DIRECTORIES ==="

mkdir -p "$WORKSPACE/nnUNet_raw"
mkdir -p "$WORKSPACE/nnUNet_preprocessed"
mkdir -p "$WORKSPACE/nnUNet_results"

echo "=== VERIFY STORAGE DIRECTORIES ==="

ls -ld "$WORKSPACE/nnUNet_raw"
ls -ld "$WORKSPACE/nnUNet_preprocessed"
ls -ld "$WORKSPACE/nnUNet_results"

echo "=== AVAILABLE DISK SPACE ==="

df -h "$WORKSPACE"

echo "PASS: Storage setup completed"
