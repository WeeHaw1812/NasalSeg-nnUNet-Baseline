"""Prepare the original NasalSeg dataset for nnU-Net v2.

EXP00: Original dataset baseline.
No manual geometry, voxel or label modifications.
"""

import argparse
import os
import hashlib
import json
import shutil
from pathlib import Path
from zipfile import ZipFile


PROJECT_ROOT = Path(__file__).resolve().parents[1]

EXPECTED_MD5 = "ba83df47974d907798542101fa43ac7d"
DATASET_NAME = "Dataset502_NasalSegOriginal"
PATIENT_IDS = [f"P{i:03d}" for i in range(1, 131)]

DATASET_JSON = {
    "channel_names": {
        "0": "CT"
    },
    "labels": {
        "background": 0,
        "maxillary_sinus_right": 1,
        "maxillary_sinus_left": 2,
        "nasal_cavity_right": 3,
        "nasal_cavity_left": 4,
        "nasal_pharynx": 5
    },
    "numTraining": 130,
    "file_ending": ".nrrd"
}


def file_checksum(path, algorithm):
    digest = hashlib.new(algorithm)

    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)

    return digest.hexdigest()


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--zip",
        type=Path,
        default=PROJECT_ROOT / "dataset" / "NasalSeg.zip"
    )

    parser.add_argument(
        "--raw-dir",
        type=Path,
        default=Path(
            os.environ.get("nnUNet_raw")
            or PROJECT_ROOT / "nnUNet_raw"
        )
    )

    args = parser.parse_args()

    zip_path = args.zip.resolve()
    target = args.raw_dir.resolve() / DATASET_NAME

    print("=== EXP00 DATASET PREPARATION ===")
    print("Source:", zip_path)
    print("Target:", target)

    require(zip_path.is_file(), "Source ZIP not found")
    require(not target.exists(), "Target already exists")

    print("\n=== SOURCE CHECKSUM ===")

    actual_md5 = file_checksum(zip_path, "md5")

    print("Expected:", EXPECTED_MD5)
    print("Actual:  ", actual_md5)

    require(
        actual_md5 == EXPECTED_MD5,
        "Original ZIP checksum mismatch"
    )

    print("PASS: Original source checksum")

    mapping = {}

    for patient in PATIENT_IDS:
        mapping[f"images/{patient}_img.nrrd"] = (
            f"imagesTr/{patient}_0000.nrrd"
        )

        mapping[f"labels/{patient}_seg.nrrd"] = (
            f"labelsTr/{patient}.nrrd"
        )

    with ZipFile(zip_path, "r") as archive:

        print("\n=== ZIP INTEGRITY ===")

        require(
            archive.testzip() is None,
            "Corrupted ZIP archive"
        )

        files = [
            n for n in archive.namelist()
            if not n.endswith("/")
        ]

        require(
            len(files) == 260 and set(files) == set(mapping),
            "Unexpected ZIP structure"
        )

        print("PASS: 130 CT images and 130 masks")

        target.mkdir(parents=True, exist_ok=False)

        try:
            (target / "imagesTr").mkdir()
            (target / "labelsTr").mkdir()

            verified = 0

            print("\n=== COPY AND VERIFY ===")

            for source_name, destination_name in mapping.items():

                original_bytes = archive.read(source_name)
                destination = target / destination_name

                destination.write_bytes(original_bytes)

                source_hash = hashlib.sha256(
                    original_bytes
                ).hexdigest()

                destination_hash = file_checksum(
                    destination, "sha256"
                )

                require(
                    source_hash == destination_hash,
                    f"SHA256 mismatch: {destination_name}"
                )

                verified += 1

            print(f"PASS: {verified}/260 SHA256 matches")

            print("\n=== DATASET JSON ===")

            json_path = target / "dataset.json"

            json_path.write_text(
                json.dumps(DATASET_JSON, indent=4) + "\n",
                encoding="utf-8"
            )

            print("PASS: dataset.json created")

            image_count = len(
                list((target / "imagesTr").glob("*.nrrd"))
            )

            label_count = len(
                list((target / "labelsTr").glob("*.nrrd"))
            )

            require(image_count == 130, "Invalid image count")
            require(label_count == 130, "Invalid label count")
            require(verified == 260, "Incomplete verification")

        except BaseException:
            shutil.rmtree(target)
            raise

    print("\n=== FINAL VERIFICATION ===")
    print("CT images:", image_count)
    print("Segmentation masks:", label_count)
    print("SHA256 matches:", verified)
    print("NRRD content: Unchanged")
    print("Manual geometry modification: NONE")
    print("Manual voxel modification: NONE")
    print("Manual label modification: NONE")

    print("\n========================================")
    print("FINAL RESULT: DATASET PREPARATION PASS")
    print("========================================")


if __name__ == "__main__":
    main()
