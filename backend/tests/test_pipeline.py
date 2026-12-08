import io
import os
import tempfile

os.environ["DATA_DIR"] = tempfile.mkdtemp(prefix="rhizon-tests-")

import cv2
import numpy as np
from fastapi.testclient import TestClient
from app.main import app, user
from app.vision import analyze, measure_mask

app.dependency_overrides[user] = lambda: "researcher-a"
client = TestClient(app)


def frame():
    image = np.zeros((128, 128, 3), np.uint8)
    cv2.line(image, (64, 10), (64, 115), (255, 255, 255), 3)
    return cv2.imencode(".jpg", image)[1].tobytes()


def test_no_unearned_accuracy_or_mm():
    result = analyze(frame())
    assert result["accuracy"] is None
    assert not result["validated"]
    assert result["metrics"]["length_mm"] is None
    assert result["model_3d"] is None


def test_calibration_changes_units():
    mask = np.zeros((32, 32), np.uint8)
    mask[5:25, 16] = 1
    assert measure_mask(mask, .5)["length_mm"] == 9.5


def test_ingest_requires_token_and_deduplicates():
    device = client.post("/devices", json={"name": "Lab camera"}).json()
    path = f"/ingest/{device['id']}"
    assert client.post(path, files={"image": ("root.jpg", frame())}).status_code == 401
    headers = {"X-Device-Token": device["device_token"]}
    first = client.post(path, headers=headers, files={"image": ("root.jpg", frame())})
    assert first.status_code == 201
    second = client.post(path, headers=headers, files={"image": ("root.jpg", frame())})
    assert second.json()["duplicate"]
    assert second.json()["id"] == first.json()["id"]


def test_ownership_and_invalid_image():
    stored = client.post("/measurements", files={"image": ("root.jpg", frame())}).json()
    app.dependency_overrides[user] = lambda: "researcher-b"
    try:
        assert client.get(f"/measurements/{stored['id']}/image").status_code == 404
    finally:
        app.dependency_overrides[user] = lambda: "researcher-a"
    assert client.post("/measurements", files={"image": ("bad.jpg", b"not an image")}).status_code == 422


def test_auth_fails_closed():
    del app.dependency_overrides[user]
    try:
        assert client.get("/measurements").status_code in (401, 503)
    finally:
        app.dependency_overrides[user] = lambda: "researcher-a"


def test_telegram_webhook_requires_secret():
    assert client.post("/telegram/webhook", json={"message": {"text": "/latest"}}).status_code == 401


def test_unknown_image_kind_rejected():
    assert client.get("/measurements/missing/image?kind=../../private").status_code == 422


def test_ble_telemetry_without_camera_is_not_presented_as_image():
    result = client.post("/telemetry", json={"temperature": 22.75, "soil_adc": 2100})
    assert result.status_code == 201
    assert result.json()["has_image"] is False
    item = next(m for m in client.get("/measurements").json() if m["id"] == result.json()["id"])
    assert item["moisture"] is None
    assert item["analysis"]["soil_adc"] == 2100
    assert item["analysis"]["accuracy"] is None
    assert client.get(f"/measurements/{item['id']}/image").status_code == 404


def test_ble_out_of_range_sensor_values_rejected():
    assert client.post("/telemetry", json={"temperature": 200}).status_code == 422


def test_groq_context_is_opt_in_and_provider_errors_do_not_leak_key(monkeypatch):
    from app import assistant_provider
    import httpx
    original_client = httpx.AsyncClient
    payloads = []
    def transport(request):
        import json
        payloads.append(json.loads(request.content))
        return httpx.Response(200, json={"choices": [{"message": {"content": "Research response"}}]})
    monkeypatch.setenv("GROQ_API_KEY", "private-test-token")
    monkeypatch.setattr(assistant_provider.httpx, "AsyncClient", lambda **kwargs: original_client(transport=httpx.MockTransport(transport), **kwargs))
    assert client.post("/assistant", json={"message": "Explain root observations", "share_measurements": False}).status_code == 200
    assert '"soil_adc"' not in payloads[-1]["messages"][0]["content"]
    assert client.post("/assistant", json={"message": "Explain my observations", "share_measurements": True}).status_code == 200
    assert '"soil_adc"' in payloads[-1]["messages"][0]["content"]
    def refused(request):
        return httpx.Response(401, json={"error": "private-test-token"})
    monkeypatch.setattr(assistant_provider.httpx, "AsyncClient", lambda **kwargs: original_client(transport=httpx.MockTransport(refused), **kwargs))
    response = client.post("/assistant", json={"message": "Question"})
    assert response.status_code == 503
    assert "private-test-token" not in response.text


def test_local_preview_is_restricted_to_loopback_and_explicit_origin(monkeypatch):
    monkeypatch.setenv("ENABLE_LOCAL_PREVIEW", "1")
    headers = {"Origin": "http://127.0.0.1:5173", "X-Rhizon-Preview": "1"}
    local = TestClient(app, client=("127.0.0.1", 1234))
    remote = TestClient(app, client=("192.168.1.99", 1234))
    assert local.post("/local-preview/session", headers=headers).status_code == 200
    assert local.post("/local-preview/session", headers={"Origin": "https://untrusted.example", "X-Rhizon-Preview": "1"}).status_code == 403
    assert remote.post("/local-preview/session", headers=headers).status_code == 403
