"""Train on researcher-annotated RHIZON data; never run as proof of accuracy.
Folder layout: dataset/{train,val,test}/{images,masks}/<same-stem>.png
Split by plant/session BEFORE export, never neighboring frames across splits.
"""
import argparse
import json
from pathlib import Path

import numpy as np
import torch
from PIL import Image
from torch.utils.data import DataLoader, Dataset

from app.model import TinyUNet


class Roots(Dataset):
    def __init__(self, root):
        self.root = Path(root)
        self.files = sorted((self.root / "images").glob("*.png"))
        if not self.files:
            raise ValueError(f"No annotated PNGs in {root}/images")
        for image in self.files:
            if not (self.root / "masks" / image.name).exists():
                raise ValueError(f"Missing mask for {image.name}")

    def __len__(self):
        return len(self.files)

    def __getitem__(self, index):
        image = self.files[index]
        x = np.array(Image.open(image).convert("RGB").resize((256, 256)), dtype=np.float32) / 255
        y = np.array(Image.open(self.root / "masks" / image.name).convert("L").resize(
            (256, 256), Image.Resampling.NEAREST)) > 127
        return torch.from_numpy(x.transpose(2, 0, 1).copy()), torch.from_numpy(y[None].astype(np.float32))


def score(model, loader, device):
    tp = fp = fn = 0
    model.eval()
    with torch.inference_mode():
        for x, y in loader:
            predicted = model(x.to(device)).sigmoid().cpu() >= .5
            truth = y >= .5
            tp += int((predicted & truth).sum())
            fp += int((predicted & ~truth).sum())
            fn += int((~predicted & truth).sum())
    return {"dice": 2 * tp / max(1, 2 * tp + fp + fn),
            "iou": tp / max(1, tp + fp + fn),
            "precision": tp / max(1, tp + fp), "recall": tp / max(1, tp + fn)}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("dataset", type=Path)
    parser.add_argument("--epochs", type=int, default=40)
    parser.add_argument("--output", type=Path, default=Path("models/root_unet.pt"))
    args = parser.parse_args()
    torch.manual_seed(42)
    datasets = {split: Roots(args.dataset / split) for split in ("train", "val", "test")}
    # Exact image duplicates across splits invalidate independent evaluation.
    import hashlib
    hashes = {}
    for split, dataset in datasets.items():
        for file in dataset.files:
            digest = hashlib.sha256(file.read_bytes()).hexdigest()
            if digest in hashes and hashes[digest] != split:
                raise ValueError("Duplicate image across dataset splits")
            hashes[digest] = split
    loaders = {s: DataLoader(d, batch_size=4, shuffle=s == "train") for s, d in datasets.items()}
    device = "cuda" if torch.cuda.is_available() else "cpu"
    model = TinyUNet().to(device)
    optimizer = torch.optim.Adam(model.parameters(), lr=1e-3)
    best = -1
    args.output.parent.mkdir(parents=True, exist_ok=True)
    for epoch in range(args.epochs):
        model.train()
        for x, y in loaders["train"]:
            optimizer.zero_grad()
            loss = torch.nn.functional.binary_cross_entropy_with_logits(model(x.to(device)), y.to(device))
            loss.backward()
            optimizer.step()
        metrics = score(model, loaders["val"], device)
        print(json.dumps({"epoch": epoch + 1, "validation": metrics}))
        if metrics["dice"] > best:
            best = metrics["dice"]
            torch.save({"state_dict": model.cpu().state_dict(), "validation": metrics,
                        "validated_on_rhizon": False}, args.output)
            model.to(device)
    checkpoint = torch.load(args.output, map_location=device, weights_only=True)
    model.load_state_dict(checkpoint["state_dict"])
    report = {"test": score(model, loaders["test"], device),
              "counts": {s: len(d) for s, d in datasets.items()},
              "note": "Segmentation metrics are not diagnostic accuracy or physical measurement error."}
    args.output.with_suffix(".metrics.json").write_text(json.dumps(report, indent=2))
    print(json.dumps(report))


if __name__ == "__main__":
    main()
