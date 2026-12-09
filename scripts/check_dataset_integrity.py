"""Run official nnU-Net dataset integrity verification for EXP00."""

from pathlib import Path

from nnunetv2.paths import nnUNet_raw
from nnunetv2.experiment_planning.verify_dataset_integrity import (
    verify_dataset_integrity,
)


def main():
    dataset_name = "Dataset502_NasalSegOriginal"

    if nnUNet_raw is None:
        raise RuntimeError("nnUNet_raw is not configured")

    dataset_path = Path(nnUNet_raw) / dataset_name

    if not dataset_path.is_dir():
        raise FileNotFoundError(dataset_path)

    print("=== EXP00 OFFICIAL DATASET INTEGRITY CHECK ===")
    print("Dataset:", dataset_path)
    print("Manual data modification: NONE")

    verify_dataset_integrity(
        str(dataset_path),
        num_processes=8
    )

    print("FINAL RESULT: INTEGRITY FUNCTION COMPLETED")


if __name__ == "__main__":
    main()
