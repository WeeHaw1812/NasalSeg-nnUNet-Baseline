"""Verify the original nnU-Net five-fold split for EXP00."""

import hashlib
import json
import os
from collections import Counter
from pathlib import Path


DATASET_NAME = "Dataset502_NasalSegOriginal"
CONFIGURATION = "nnUNetPlans_3d_fullres"

EXPECTED_IDS = {f"P{i:03d}" for i in range(1, 131)}

EXPECTED_SHA256 = (
    "1fc8892673722adf2959b05802ee48ca2"
    "32c4465b0ec4ac4c17e45586736cda8"
)

SEED = 12345
N_SPLITS = 5


def require(condition, message):
    if not condition:
        raise RuntimeError(f"FAIL: {message}")


def main():
    import numpy as np

    from nnunetv2.utilities.crossval_split import (
        generate_crossval_split,
    )
    from nnunetv2.training.dataloading.nnunet_dataset import (
        infer_dataset_class,
    )

    print("=" * 65)
    print("EXP00 - CROSS-VALIDATION SPLIT VERIFICATION")
    print("=" * 65)

    preprocessed_root = os.environ.get("nnUNet_preprocessed")

    require(
        preprocessed_root,
        "nnUNet_preprocessed is not configured",
    )

    dataset_dir = Path(preprocessed_root) / DATASET_NAME
    configuration_dir = dataset_dir / CONFIGURATION
    split_file = dataset_dir / "splits_final.json"

    require(
        configuration_dir.is_dir(),
        "Preprocessed configuration directory not found",
    )

    require(
        split_file.is_file(),
        "splits_final.json not found",
    )

    # Verify the original split file checksum.
    actual_sha256 = hashlib.sha256(
        split_file.read_bytes()
    ).hexdigest()

    require(
        actual_sha256 == EXPECTED_SHA256,
        "Original split checksum mismatch",
    )

    print(f"SHA256: {actual_sha256}")
    print("PASS: Original split checksum")

    # Obtain identifiers using nnU-Net's dataset class.
    dataset_class = infer_dataset_class(
        str(configuration_dir)
    )

    identifiers = list(
        dataset_class.get_identifiers(
            str(configuration_dir)
        )
    )

    require(
        len(identifiers) == 130,
        "Expected exactly 130 preprocessed cases",
    )

    require(
        set(identifiers) == EXPECTED_IDS,
        "Preprocessed patient identifiers mismatch",
    )

    print("PASS: Preprocessed patient identifiers (130/130)")

    # Load existing splits without modifying the file.
    with split_file.open("r", encoding="utf-8") as f:
        splits = json.load(f)

    require(
        isinstance(splits, list) and len(splits) == N_SPLITS,
        "Expected exactly five folds",
    )

    train_counter = Counter()
    val_counter = Counter()

    for fold, split in enumerate(splits):
        require(
            isinstance(split, dict)
            and set(split) == {"train", "val"},
            f"Fold {fold}: invalid split structure",
        )

        train = split["train"]
        val = split["val"]

        require(
            isinstance(train, list)
            and isinstance(val, list),
            f"Fold {fold}: invalid train/val lists",
        )

        require(
            all(isinstance(x, str) for x in train + val),
            f"Fold {fold}: invalid patient identifiers",
        )

        require(
            len(train) == 104,
            f"Fold {fold}: expected 104 training cases",
        )

        require(
            len(val) == 26,
            f"Fold {fold}: expected 26 validation cases",
        )

        train_set = set(train)
        val_set = set(val)

        require(
            len(train_set) == len(train),
            f"Fold {fold}: duplicate training cases",
        )

        require(
            len(val_set) == len(val),
            f"Fold {fold}: duplicate validation cases",
        )

        require(
            not train_set.intersection(val_set),
            f"Fold {fold}: train/validation overlap",
        )

        require(
            train_set.union(val_set) == EXPECTED_IDS,
            f"Fold {fold}: incomplete patient coverage",
        )

        train_counter.update(train)
        val_counter.update(val)

        print(
            f"PASS: Fold {fold} | "
            f"Train={len(train)} | "
            f"Val={len(val)} | "
            "Overlap=0"
        )

    require(
        train_counter == Counter(
            {patient: 4 for patient in EXPECTED_IDS}
        ),
        "Invalid training frequency across folds",
    )

    require(
        val_counter == Counter(
            {patient: 1 for patient in EXPECTED_IDS}
        ),
        "Invalid validation frequency across folds",
    )

    print("PASS: Every patient appears in training four times")
    print("PASS: Every patient appears in validation once")

    # Reproduce the official nnU-Net split in memory.
    all_keys_sorted = list(np.sort(identifiers))

    official_splits = generate_crossval_split(
        all_keys_sorted,
        seed=SEED,
        n_splits=N_SPLITS,
    )

    require(
        splits == official_splits,
        "Existing splits differ from official nnU-Net splits",
    )

    print("PASS: Exact match with official nnU-Net algorithm")
    print(f"Random seed: {SEED}")
    print(f"Number of folds: {N_SPLITS}")

    require(
        hashlib.sha256(split_file.read_bytes()).hexdigest()
        == EXPECTED_SHA256,
        "Split file changed during verification",
    )

    print("PASS: Original split file unchanged")
    print("=" * 65)
    print("FINAL RESULT: CROSS-VALIDATION SPLITS PASS")
    print("=" * 65)


if __name__ == "__main__":
    main()
