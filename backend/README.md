# UniBook Backend (`Pingora + Spring Boot + PostgreSQL + Python OpenCV/EasyOCR`)

Kiến trúc Backend 4 khối core trong Docker Compose (không cần Redis hay MinIO):
1. **Cloudflare Pingora (`gateway-pingora`, Rust)**: Edge Reverse Proxy & Load Balancer (`RoundRobin` + active health check + failover), nâng cấp WebSocket `/ws`, `pingora-limits` Rate Limiting (`429`), giới hạn upload `15MB` / `15s`, `/gateway/health` & `/gateway/metrics`.
2. **Spring Boot Modular Monolith (`api-spring`, Java 21 LTS, `2+` replicas)**: Gradle Kotlin DSL, Virtual Threads, Flyway, Actuator readiness, ShedLock JDBC, chuẩn lỗi hợp nhất cho Flutter.
3. **PostgreSQL 16+ (`postgres`)**: CSDL ACID chính + `pg_trgm`/`unaccent` + `shedlock` (các bảng session/OTP/queue sẽ mở rộng dần ở Phase 1–6).
4. **Python CV/OCR (`ocr-python`, FastAPI + OpenCV + EasyOCR)**: Dịch vụ nội bộ tuyệt đối không mở port ra host, bảo vệ bởi `X-Internal-Secret`, pre-bake model EasyOCR `['vi', 'en']` khi build (CPU-only mặc định, hỗ trợ GPU qua `docker-compose.gpu.yml`).

## Quick Start

1. Tạo file môi trường cục bộ từ mẫu (không commit `.env`):
   ```bash
   cp backend/.env.example backend/.env
   ```
2. Khởi chạy toàn bộ 4 khối core (5 containers):
   ```bash
   docker compose -f backend/docker-compose.yml --env-file backend/.env up -d --build
   ```
   *(Tùy chọn NVIDIA GPU)*:
   ```bash
   docker compose -f backend/docker-compose.yml -f backend/docker-compose.gpu.yml --env-file backend/.env up -d --build
   ```
3. Kiểm tra nhanh qua Pingora Edge Gateway:
   ```bash
   curl http://localhost:8080/gateway/health
   curl -i http://localhost:8080/api/v1/system/ping
   curl http://localhost:8080/gateway/metrics
   ```

## Phase Status
- **Phase 0 (`feat/be-p0-infra-pingora`)**: Infrastructure skeleton, 4-block Docker Compose, Pingora LB/failover/rate-limit, Spring Boot x2 skeleton + Flyway `V1`, Python FastAPI + pre-baked EasyOCR + `X-Internal-Secret`.
  - Chạy kiểm chứng tự động:
    - PowerShell: `pwsh -File backend/scripts/verify-p0.ps1` (hoặc `powershell -ExecutionPolicy Bypass -File backend/scripts/verify-p0.ps1`)
    - Bash: `bash backend/scripts/verify-p0.sh`
