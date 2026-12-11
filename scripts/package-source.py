"""Create a source-only handoff without SDKs, environments, secrets or patient data."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import os

root = Path(__file__).resolve().parent.parent
output = root / "output"
output.mkdir(exist_ok=True)
excluded = {".tools", ".venv", ".git", ".dart_tool", ".kotlin", "build", "__pycache__", ".pytest_cache", "data", "output", ".gradle", "failures", "projects", ".temp"}
with ZipFile(output / "rhizon-source.zip", "w", ZIP_DEFLATED) as archive:
    for directory, dirs, files in os.walk(root):
        dirs[:] = [name for name in dirs if name not in excluded]
        for name in files:
            file = Path(directory) / name
            relative = file.relative_to(root)
            if name in {".env", "local.json", "secrets.h", "local.properties"} or name.endswith('-local.json') or file.suffix in {".jks", ".keystore", ".pem", ".key", ".pt", ".db", ".sqlite", ".sqlite3"}:
                continue
            archive.write(file, Path("rhizon") / relative)
print(output / "rhizon-source.zip")
