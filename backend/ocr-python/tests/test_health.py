"""Unit tests for internal FastAPI health and X-Internal-Secret enforcement."""

from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import app


def test_internal_health_reports_up_after_lifespan(monkeypatch) -> None:
    monkeypatch.setenv("OCR_SKIP_MODEL_WARMUP", "true")
    monkeypatch.setenv("INTERNAL_OCR_SECRET", "test-secret-123")
    get_settings.cache_clear()

    with TestClient(app) as client:
        res = client.get("/internal/health")
        assert res.status_code == 200
        body = res.json()
        assert body["status"] == "UP"
        assert body["modelsLoaded"] is True
        assert body["languages"] == ["vi", "en"]


def test_internal_ping_enforces_secret_header(monkeypatch) -> None:
    monkeypatch.setenv("OCR_SKIP_MODEL_WARMUP", "true")
    monkeypatch.setenv("INTERNAL_OCR_SECRET", "test-secret-123")
    get_settings.cache_clear()

    with TestClient(app) as client:
        missing = client.get("/internal/ping")
        assert missing.status_code == 401

        wrong = client.get("/internal/ping", headers={"X-Internal-Secret": "wrong"})
        assert wrong.status_code == 403

        ok = client.get("/internal/ping", headers={"X-Internal-Secret": "test-secret-123"})
        assert ok.status_code == 200
        assert ok.json()["service"] == "unibook-ocr-python"
