"""Pull actual screenshots created by NativeSmokeTest; never substitutes browser renders."""
from pathlib import Path
import argparse, shutil, subprocess

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser()
parser.add_argument("--variant", default="phone")
parser.add_argument("--serial", default="emulator-5554")
args = parser.parse_args()
assert args.variant.replace("-", "").isalnum()
bundled = root / ".tools/android-sdk/platform-tools/adb.exe"
adb = str(bundled) if bundled.exists() else shutil.which("adb")
assert adb, "Install Android platform-tools and put adb on PATH"
prefix = [adb, "-s", args.serial]
names = subprocess.check_output(prefix + ["shell", "run-as", "kz.rhizon.nativeapp", "ls", "files/native-review"]).decode().split()
output = root / ".impeccable/review/native"
output.mkdir(parents=True, exist_ok=True)
for name in names:
    if name.endswith(".png") and "/" not in name:
        data = subprocess.check_output(prefix + ["exec-out", "run-as", "kz.rhizon.nativeapp", "cat", "files/native-review/" + name])
        assert data.startswith(b"\x89PNG")
        (output / name.replace("phone-", args.variant + "-", 1)).write_bytes(data)
print(f"Collected {len(names)} actual Android captures: {args.variant}")
