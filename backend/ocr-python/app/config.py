"""Configuration for the internal Python CV/OCR service."""

from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_host: str = "0.0.0.0"
    app_port: int = 8000
    internal_ocr_secret: str = "dev-only-override-in-env"
    media_root: str = "/data/media"
    easyocr_module_path: str = "/opt/easyocr_models"
    ocr_use_gpu: bool = False
    ocr_max_concurrency: int = 2
    ocr_skip_model_warmup: bool = False
    ocr_blur_min_variance: float = 80.0
    ocr_glare_max_ratio: float = 0.18
    ocr_auto_approve_threshold: float = 0.85
    ocr_manual_review_min_threshold: float = 0.50


@lru_cache
def get_settings() -> Settings:
    return Settings()
