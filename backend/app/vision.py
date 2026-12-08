"""Visible-root morphology. Threshold mode is a baseline, never a trained model."""
import base64
import io
import cv2
import numpy as np
from PIL import Image
from skimage.morphology import skeletonize


def decode_image(raw: bytes) -> np.ndarray:
    if len(raw) > 8 * 1024 * 1024:
        raise ValueError("Image exceeds 8 MB")
    try:
        with Image.open(io.BytesIO(raw)) as header:
            if header.width * header.height > 16_000_000:
                raise ValueError("Image exceeds 16 megapixels")
    except (OSError, Image.DecompressionBombError) as error:
        raise ValueError("Invalid or excessively large image") from error
    image = cv2.imdecode(np.frombuffer(raw, np.uint8), cv2.IMREAD_COLOR)
    if image is None or min(image.shape[:2]) < 16:
        raise ValueError("Invalid JPEG/PNG image")
    if image.shape[0] * image.shape[1] > 16_000_000:
        raise ValueError("Image exceeds 16 megapixels")
    return image


def measure_mask(mask: np.ndarray, mm_per_pixel: float | None) -> dict:
    mask = mask.astype(bool)
    skeleton = skeletonize(mask)
    # Count each horizontal/vertical/diagonal edge once, not just pixels.
    length_px = float((skeleton[:, 1:] & skeleton[:, :-1]).sum()
                      + (skeleton[1:, :] & skeleton[:-1, :]).sum())
    length_px += float(((skeleton[1:, 1:] & skeleton[:-1, :-1]).sum()
                       + (skeleton[1:, :-1] & skeleton[:-1, 1:]).sum()) * np.sqrt(2))
    distances = cv2.distanceTransform(mask.astype(np.uint8), cv2.DIST_L2, 5)
    diameters = 2 * distances[skeleton]
    neighbors = cv2.filter2D(skeleton.astype(np.uint8), cv2.CV_16S,
                           np.ones((3, 3), np.int16)) - skeleton.astype(np.int16)
    junctions = ((neighbors >= 3) & skeleton).astype(np.uint8)
    branch_regions = cv2.connectedComponents(junctions, connectivity=8)[0] - 1
    return {
        "length_px": round(length_px, 2),
        "length_mm": round(length_px * mm_per_pixel, 2) if mm_per_pixel else None,
        "diameter_mm": round(float(np.median(diameters)) * mm_per_pixel, 2)
        if mm_per_pixel and len(diameters) else None,
        "branch_regions": int(branch_regions),
        "coverage_percent": round(float(mask.mean() * 100), 2),
        "calibrated": mm_per_pixel is not None,
    }


def analyze(raw: bytes, mm_per_pixel: float | None = None, model_path: str = "") -> dict:
    image = decode_image(raw)
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    gray = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8)).apply(gray)
    gray = cv2.GaussianBlur(gray, (3, 3), 0)
    method = "threshold_baseline"
    if model_path:
        import torch
        from .model import TinyUNet
        checkpoint = torch.load(model_path, map_location="cpu", weights_only=True)
        model = TinyUNet()
        model.load_state_dict(checkpoint["state_dict"])
        model.eval()
        rgb = cv2.cvtColor(cv2.resize(image, (256, 256)), cv2.COLOR_BGR2RGB)
        tensor = torch.from_numpy(rgb.transpose(2, 0, 1).copy()).float()[None] / 255
        with torch.inference_mode():
            predicted = model(tensor).sigmoid()[0, 0].numpy()
        mask = cv2.resize(predicted, (image.shape[1], image.shape[0])) >= .5
        method = "rhizon_unet_unvalidated"
    else:
        _, threshold = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
        mask = threshold > 0
    overlay = image.copy()
    overlay[mask] = (overlay[mask] * .45 + np.array([100, 200, 0]) * .55).astype(np.uint8)
    _, encoded = cv2.imencode(".png", overlay)
    _, encoded_mask = cv2.imencode(".png", mask.astype(np.uint8) * 255)
    return {
        "method": method, "validated": False, "accuracy": None,
        "warning": "Visible roots only. Segmentation requires researcher review; not a diagnosis."
        if model_path else "Baseline thresholding, not trained AI. Review mask before interpreting metrics.",
        "metrics": measure_mask(mask, mm_per_pixel),
        "overlay_base64": base64.b64encode(encoded).decode(),
        "mask_base64": base64.b64encode(encoded_mask).decode(),
        "model_3d": None,
        "model_3d_status": "Requires overlapping multi-view images and calibration",
    }
