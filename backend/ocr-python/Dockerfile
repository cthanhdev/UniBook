FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    EASYOCR_MODULE_PATH=/opt/easyocr_models

RUN apt-get update \
    && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 libgomp1 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install CPU-only PyTorch first to avoid pulling large CUDA runtime libraries.
RUN pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu torch torchvision

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Pre-bake EasyOCR detection and recognition models for Vietnamese + English into image.
RUN mkdir -p /opt/easyocr_models \
    && python -c "import easyocr; easyocr.Reader(['vi', 'en'], gpu=False, model_storage_directory='/opt/easyocr_models', download_enabled=True)"

COPY pyproject.toml ./
COPY app ./app
COPY tests ./tests

EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
