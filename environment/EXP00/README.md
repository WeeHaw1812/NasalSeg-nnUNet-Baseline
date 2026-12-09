# EXP00 Environment Snapshot

## Purpose

This directory records the software and hardware environment
used for the official EXP00 nnU-Net baseline experiment.

Snapshot date: 2026-12-09

## Core environment

- OS: Ubuntu 24.04.5 LTS
- Python: 3.11.18
- pip: 26.3
- PyTorch: 2.14.1+cu132
- Torchvision: 0.29.1+cu132
- nnU-Net: 2.8.1
- CUDA runtime: 13.2
- CUDA toolkit: 13.2.86
- NVIDIA driver: 615.71.09
- GPU: NVIDIA RTX 3090 24 GB

## Source provenance

Snapshot repository commit:

4a74240e3ceba5b505396c38907df0ffd6646994

Frozen nnU-Net source tree:

a5d96e3cf4d01ff89acd0e2fc2834c0b731ee784

The repository commit may change when experiment scripts
or documentation are added.

The nnU-Net source tree must remain unchanged for EXP00.

## Snapshot files

- pip-freeze.txt: original pip freeze output
- requirements.txt: pinned non-editable packages
- packages.json: installed package inventory
- system-info.txt: hardware and system information
- source-info.txt: source provenance
- SHA256SUMS: snapshot integrity checksums

## Environment restoration

The following procedure is intended for a NEW Linux
environment, not the current working training environment.

1. Clone the experiment repository.

2. Verify the nnU-Net source tree:

   git rev-parse HEAD:nnUNet

3. Verify snapshot integrity:

   (cd environment/EXP00 && sha256sum -c SHA256SUMS)

4. Create a virtual environment using Python 3.11.18.

   python3.11 -m venv /venv/nasalseg_exp00

   source /venv/nasalseg_exp00/bin/activate

5. Install the recorded build tools:

   python -m pip install pip==26.3 setuptools==84.2.1 wheel==0.48.0

6. Restore pinned dependencies with CUDA wheel access:

   python -m pip install -r environment/EXP00/requirements.txt --extra-index-url https://download.pytorch.org/whl/cu132

7. Install nnU-Net from the repository:

   python -m pip install --no-deps --no-build-isolation -e ./nnUNet

8. Verify dependency compatibility:

   python -m pip check

9. Configure storage and environment variables:

   bash scripts/setup_storage.sh

   source scripts/setup_env.sh

10. Verify the runtime environment:

    python scripts/verify_setup.py

11. Compare installed package names and versions against
    packages.json before starting training.

## Limitations

The snapshot records installed package versions and source
provenance, but is not a hash-locked dependency specification.

The restoration procedure has not yet been tested in a
separate environment.

Identical package versions do not guarantee bitwise
identical training results.

Hardware, drivers, random initialization and nondeterministic
GPU operations may affect reproducibility.

The environment snapshot does not resolve the original
NasalSeg dataset geometry inconsistencies.
