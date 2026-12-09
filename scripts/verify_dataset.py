"""Independently verify EXP00 against the original NasalSeg ZIP."""

import argparse
import os
import csv
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

from prepare_dataset import (
    PROJECT_ROOT,
    EXPECTED_MD5,
    DATASET_NAME,
    PATIENT_IDS,
    DATASET_JSON,
    file_checksum,
    require,
)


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

    print("=== EXP00 INDEPENDENT DATASET VERIFICATION ===")
    print("Source:", zip_path)
    print("Target:", target)

    require(zip_path.is_file(), "Source ZIP not found")
    require(target.is_dir(), "Target dataset not found")

    require(
        file_checksum(zip_path, "md5") == EXPECTED_MD5,
        "Source ZIP checksum mismatch"
    )

    print("PASS: Original ZIP checksum")

    mapping = {}

    for patient in PATIENT_IDS:
        mapping[f"images/{patient}_img.nrrd"] = (
            f"imagesTr/{patient}_0000.nrrd"
        )
        mapping[f"labels/{patient}_seg.nrrd"] = (
            f"labelsTr/{patient}.nrrd"
        )

    expected_files = set(mapping.values()) | {"dataset.json"}

    actual_files = {
        p.relative_to(target).as_posix()
        for p in target.rglob("*")
        if p.is_file()
    }

    require(
        actual_files == expected_files,
        "Missing or unexpected dataset files"
    )

    print("PASS: Exact dataset file structure")

    actual_json = json.loads(
        (target / "dataset.json").read_text(encoding="utf-8")
    )

    require(
        actual_json == DATASET_JSON,
        "dataset.json mismatch"
    )

    print("PASS: dataset.json")

    rows = []

    with ZipFile(zip_path, "r") as archive:
        for source, destination in mapping.items():

            source_hash = hashlib.sha256(
                archive.read(source)
            ).hexdigest()

            target_hash = file_checksum(
                target / destination, "sha256"
            )

            require(
                source_hash == target_hash,
                f"SHA256 mismatch: {destination}"
            )

            rows.append({
                "source": source,
                "destination": destination,
                "source_sha256": source_hash,
                "destination_sha256": target_hash,
                "status": "PASS"
            })

    require(len(rows) == 260, "Incomplete verification")

    report_dir = PROJECT_ROOT / "reports" / "EXP00"
    report_dir.mkdir(parents=True, exist_ok=True)

    manifest = report_dir / "dataset_sha256_manifest.csv"

    with manifest.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(
            f,
            fieldnames=[
                "source",
                "destination",
                "source_sha256",
                "destination_sha256",
                "status"
            ]
        )

        writer.writeheader()
        writer.writerows(rows)

    print("PASS: 260/260 SHA256 matches")
    print("Manifest:", manifest)
    print("FINAL RESULT: ORIGINAL DATASET VERIFICATION PASS")


if __name__ == "__main__":
    main()
