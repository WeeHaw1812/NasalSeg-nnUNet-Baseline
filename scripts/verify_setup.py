import os
import sys
from pathlib import Path
from importlib.metadata import version

import torch
import nnunetv2
from nnunetv2 import paths


print("=== PYTHON ENVIRONMENT ===")

print("Python:", sys.version)
print("Executable:", sys.executable)

assert sys.version_info >= (3, 11)
assert Path(sys.prefix) == Path("/venv/nasalseg_exp00")

print("PASS: Python environment")


print("\n=== PACKAGE VERSIONS ===")

print("nnU-Net:", version("nnunetv2"))
print("PyTorch:", torch.__version__)

assert version("nnunetv2") == "2.8.1"
assert torch.__version__ == "2.14.1+cu132"

print("PASS: Package versions")


print("\n=== SOURCE CODE VERIFICATION ===")

project_root = Path(__file__).resolve().parents[1]

expected_source = (
    project_root / "nnUNet/nnunetv2/__init__.py"
)

actual_source = Path(nnunetv2.__file__).resolve()

print("Actual:", actual_source)
print("Expected:", expected_source)

assert actual_source == expected_source

print("PASS: Runtime source")


print("\n=== GPU VERIFICATION ===")

assert torch.cuda.is_available()

print("GPU:", torch.cuda.get_device_name(0))
print("CUDA:", torch.version.cuda)
print("cuDNN:", torch.backends.cudnn.version())

gpu_memory = torch.cuda.get_device_properties(0).total_memory

print("VRAM (GiB):", round(gpu_memory / 1024**3, 2))

assert "RTX 3090" in torch.cuda.get_device_name(0)
assert torch.version.cuda == "13.2"

x = torch.ones((32, 32), device="cuda")
y = x @ x

assert torch.all(y == 32).item()

print("PASS: GPU computation")


print("\n=== NNUNET STORAGE VERIFICATION ===")

expected_paths = {
    "nnUNet_raw": "/workspace/nnUNet_raw",
    "nnUNet_preprocessed": "/workspace/nnUNet_preprocessed",
    "nnUNet_results": "/workspace/nnUNet_results",
}

for name, expected in expected_paths.items():
    actual = os.environ.get(name)
    resolved = getattr(paths, name)

    print(f"{name}: {actual}")

    assert actual == expected
    assert resolved == expected
    assert Path(expected).is_dir()
    assert os.access(expected, os.W_OK)

    print("PASS: Storage path")


print("\n========================================")
print("FINAL RESULT: SETUP PASS")
print("========================================")
