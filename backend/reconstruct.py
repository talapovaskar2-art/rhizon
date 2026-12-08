"""Offline COLMAP adapter for a calibrated multiview capture folder.
No hidden roots are reconstructed; output is not metrically scaled automatically.
"""
import argparse
import json
import shutil
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("workspace", type=Path, help="Folder with images/ and calibration.json")
parser.add_argument("--colmap", default="colmap")
args = parser.parse_args()
images = list((args.workspace / "images").glob("*.jpg")) + list((args.workspace / "images").glob("*.png"))
if len(images) < 3:
    parser.error("At least three overlapping images from different positions are required")
if not (args.workspace / "calibration.json").exists():
    parser.error("Supply calibration.json with intrinsics and scale reference; do not claim millimetric geometry without it")
calibration = json.loads((args.workspace / "calibration.json").read_text())
if not calibration.get("intrinsics") or not calibration.get("scale_reference_mm"):
    parser.error("Calibration needs intrinsics and scale_reference_mm")
if not shutil.which(args.colmap):
    parser.error("Install COLMAP and pass --colmap path")
subprocess.run([args.colmap, "automatic_reconstructor", "--workspace_path", str(args.workspace.resolve()),
                "--image_path", str((args.workspace / "images").resolve())], check=True)
(args.workspace / "RHIZON-status.json").write_text(json.dumps({
    "status": "colmap_completed", "units": "arbitrary",
    "calibration_supplied_but_not_applied": True,
    "warning": "Inspect registration and apply scale/reference alignment before quantitative use. Visible surfaces only."
}, indent=2))
