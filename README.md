# NasalSeg-nnUNet-Baseline

## Objective

Establish an independent nnU-Net v2 baseline for
3D nasal cavity and paranasal sinus segmentation
using the original NasalSeg dataset.

## Dataset

- Name: NasalSeg
- Source: https://zenodo.org/records/13893419
- Number of CT scans: 130
- Number of foreground classes: 5
- Original file format: NRRD

## Experimental Protocol

- Experiment ID: EXP00
- Dataset ID: 502
- Original images and segmentation masks
- No manual geometry correction
- No manual annotation modification
- Official nnU-Net planning and preprocessing
- Standard nnU-Net training pipeline
- Five-fold cross-validation

## Official Workflow

1. Installation and Setup
2. Prepare a Dataset
3. Plan and Preprocess
4. Train Models

## Development Workflow

Local development -> Git commit -> GitHub push
-> Verify commit hash on Vast.ai -> Execution

## References

- nnU-Net:
  https://github.com/MIC-DKFZ/nnUNet

- NasalSeg:
  https://github.com/YichiZhang98/NasalSeg

- NasalSeg Dataset:
  https://zenodo.org/records/13893419

## Reproducibility Scope

This project establishes an independent baseline
based on the published information and official
nnU-Net implementation.

Exact reproduction of the original published
results is not guaranteed because the complete
original training configuration is unavailable.
