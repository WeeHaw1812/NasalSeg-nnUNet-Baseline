# EXP00 - Original NasalSeg nnU-Net Baseline

## 1. Objective

Establish an independently reconstructed nnU-Net baseline
using the original public NasalSeg dataset and the official
nnU-Net v2 training pipeline.

This experiment is not claimed to be an exact reproduction
of the original authors' training configuration.

## 2. Dataset

- Dataset: NasalSeg
- Source: https://zenodo.org/records/13893419
- Dataset ID: 502
- Dataset name: Dataset502_NasalSegOriginal
- Number of patients: 130
- Number of foreground classes: 5
- File format: NRRD
- Manual geometry correction: None
- Manual voxel modification: None
- Manual annotation modification: None
- Excluded patients: None

### Label mapping

| Label | Structure |
|---|---|
| 0 | Background |
| 1 | Right maxillary sinus |
| 2 | Left maxillary sinus |
| 3 | Right nasal cavity |
| 4 | Left nasal cavity |
| 5 | Nasopharynx |

## 3. Cross-validation

- Method: Official nnU-Net five-fold cross-validation
- Number of folds: 5
- Split seed: 12345
- Shuffle: True
- Training patients per fold: 104
- Validation patients per fold: 26
- Training-validation overlap within each fold: 0

The existing splits_final.json was verified against the
official generate_crossval_split function.

Each patient appears in validation exactly once and
in training exactly four times.

The same frozen splits must be retained for EXP00.

## 4. Source code

- Framework: nnU-Net v2.8.1
- Upstream: https://github.com/MIC-DKFZ/nnUNet
- Upstream tag: v2.8.1
- Upstream commit: 468cf803df9b267150ae2b6c0c59b8ac84f16227
- Vendored source directory: nnUNet/
- Recorded source tree: a5d96e3cf4d01ff89acd0e2fc2834c0b731ee784
- Configuration freeze commit: 3639bf65270e9626e3472a5d72adcb251e84080b

No custom changes to the vendored nnU-Net training
implementation are introduced for EXP00.

## 5. Architecture and preprocessing

- Configuration: 3d_fullres
- Architecture: PlainConvUNet
- Trainer: nnUNetTrainer
- Planner: ExperimentPlanner
- Preprocessor: DefaultPreprocessor
- Image reader: SimpleITKIO
- Normalization: CTNormalization
- Number of network stages: 6
- Features per stage: [32, 64, 128, 256, 320, 320]
- Patch size (ZYX): [56, 192, 160]
- Target spacing (ZYX): approximately [1.5, 0.5859375, 0.5859375] mm
- Batch size: 2

The frozen nnUNetPlans.json is the authoritative
record of the complete planned configuration.

## 6. Training protocol

| Parameter | Value |
|---|---|
| Epochs per fold | 1000 |
| Training iterations per epoch | 250 |
| Validation iterations per epoch | 50 |
| Initial learning rate | 0.01 |
| Optimizer | SGD |
| Momentum | 0.99 |
| Nesterov | True |
| Weight decay | 0.00003 |
| Learning rate scheduler | PolyLR |
| Foreground oversampling | 0.33 |
| Loss | Dice + Cross-entropy |
| Deep supervision | Enabled |
| Checkpoint interval | 50 epochs |

Default nnU-Net data augmentation and training behavior
are retained without custom tuning.

Folds 0 through 4 will be trained sequentially from scratch.

## 7. Official training commands

Run the following commands sequentially after all
repository, environment and configuration checks pass:

    nnUNetv2_train 502 3d_fullres 0 -device cuda
    nnUNetv2_train 502 3d_fullres 1 -device cuda
    nnUNetv2_train 502 3d_fullres 2 -device cuda
    nnUNetv2_train 502 3d_fullres 3 -device cuda
    nnUNetv2_train 502 3d_fullres 4 -device cuda

These commands document the intended training protocol.
They are not instructions to start training before
the automated training script is ready.

The interrupted preliminary Fold 0 run must be archived
and must not be resumed or included in the final results.

## 8. Computing environment

- GPU: NVIDIA GeForce RTX 3090
- GPU memory: 24 GB
- Operating system: Ubuntu 24.04.5 LTS
- Python: 3.11.18
- PyTorch: 2.14.1+cu132
- CUDA runtime: 13.2
- nnU-Net: 2.8.1

The complete environment snapshot is recorded in
environment/EXP00/.

## 9. Evaluation protocol

Use the official nnU-Net final validation outputs
for each of the five folds.

Retain the following artifacts:

- checkpoint_final.pth
- checkpoint_best.pth
- training logs
- progress.png
- debug.json
- validation predictions
- validation/summary.json

Report foreground Dice scores, per-class Dice scores,
per-fold results and cross-validation variability.

Additional metrics, including HD95, may be calculated
separately using a documented evaluation procedure.

The five-fold validation results are not an independent
external test-set evaluation.

## 10. Frozen configuration files

- dataset.json
- dataset_fingerprint.json
- nnUNetPlans.json
- splits_final.json
- dataset_sha256_manifest.csv
- preprocessed_sha256.txt
- SHA256SUMS

The raw dataset manifest records 260 CT and mask files.

The preprocessed manifest records 520 files.

Verify snapshot integrity using:

    cd experiments/EXP00
    sha256sum -c SHA256SUMS

## 11. Known limitations

The original dataset integrity check reported geometry
inconsistencies in 12 cases:

- 3 spacing mismatches
- 9 origin and direction mismatches

The original dataset is intentionally retained without
manual geometry correction.

The optional integrity verification failed, while the
subsequent fingerprint extraction, planning and
preprocessing completed.

Successful preprocessing does not establish anatomical
correctness of the affected image-mask pairs.

The original publication does not provide sufficient
training details to establish exact experimental
equivalence with EXP00.

The split seed controls data partitioning but does not
guarantee deterministic model training.

Dataset fingerprinting and planning use the complete
dataset before cross-validation, following the standard
nnU-Net workflow.

Checksums establish file integrity, not clinical or
anatomical validity.
