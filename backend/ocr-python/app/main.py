"""Internal FastAPI application for UniBook CV/OCR pipelines."""

from contextlib import asynccontextmanager
import hmac
import logging
import os
from typing import Annotated, Any

from fastapi import Depends, FastAPI, Header, HTTPException, Request, status

from app.config import Settings, get_settings

logger = logging.getLogger("unibook.ocr")


def _load_easyocr_reader(settings: Settings) -> Any:
    import easyocr  # Lazy import keeps unit tests without GPU/weights lightweight.

    return easyocr.Reader(
        ["vi", "en"],
        gpu=settings.ocr_use_gpu,
        model_storage_directory=settings.easyocr_module_path,
        download_enabled=False,
    )


@asynccontextmanager
async def lifespan(app: FastAPI):
    settings = get_settings()
    app.state.models_loaded = False
    app.state.reader = None

    if settings.ocr_skip_model_warmup:
        logger.warning("Skipping EasyOCR warmup because OCR_SKIP_MODEL_WARMUP=true")
        app.state.models_loaded = True
    else:
        os.makedirs(settings.easyocr_module_path, exist_ok=True)
        logger.info("Loading pre-baked EasyOCR models (vi, en) from %s", settings.easyocr_module_path)
        app.state.reader = _load_easyocr_reader(settings)
        app.state.models_loaded = True
        logger.info("EasyOCR warmup complete (gpu=%s)", settings.ocr_use_gpu)

    yield


app = FastAPI(
    title="UniBook Internal CV/OCR Service",
    version="0.1.0",
    docs_url=None,
    redoc_url=None,
    lifespan=lifespan,
)


def verify_internal_secret(
    x_internal_secret: Annotated[str | None, Header(alias="X-Internal-Secret")] = None,
    settings: Settings = Depends(get_settings),
) -> None:
    if not x_internal_secret:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing X-Internal-Secret header",
        )
    if not hmac.compare_digest(x_internal_secret, settings.internal_ocr_secret):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid X-Internal-Secret header",
        )


@app.get("/internal/health")
def internal_health(request: Request, settings: Settings = Depends(get_settings)) -> dict[str, Any]:
    loaded = bool(getattr(request.app.state, "models_loaded", False))
    if not loaded:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="OCR models still warming up",
        )
    return {
        "status": "UP",
        "modelsLoaded": loaded,
        "languages": ["vi", "en"],
        "gpu": settings.ocr_use_gpu,
        "maxConcurrency": settings.ocr_max_concurrency,
    }


@app.get("/internal/ping", dependencies=[Depends(verify_internal_secret)])
def internal_ping(settings: Settings = Depends(get_settings)) -> dict[str, Any]:
    return {
        "service": "unibook-ocr-python",
        "status": "UP",
        "gpu": settings.ocr_use_gpu,
    }
