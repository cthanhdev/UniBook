# UniBook Backend LAB (`Spring Boot 3.4 + PostgreSQL 16 + MinIO`)

Backend tối giản phục vụ thực hành **LAB cục bộ** cho hệ thống **UniBook Campus Exchange**, tuân thủ bộ đặc tả tại [`docs/backend/LAB-BACKEND-SPEC.md`](../docs/backend/LAB-BACKEND-SPEC.md).

## 1. Yêu cầu môi trường
- **Java 21 LTS** (không cần cài Maven sẵn — dùng kèm Maven Wrapper `mvnw` / `mvnw.cmd`).
- **Docker Desktop / Docker Engine** (chạy `2` container: `postgres:16-alpine` và `cgr.dev/chainguard/minio:latest`).

## 2. Chạy nhanh trên máy cá nhân (3 bước)

```powershell
cd backend
Copy-Item .env.example .env
docker compose up -d
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"
```

- **Swagger UI:** http://localhost:8080/swagger-ui.html
- **Health Check:** http://localhost:8080/api/v1/health
- **MinIO Console:** http://localhost:9001 *(user/pass mặc định trong `.env.example`)*

### Lưu ý khi test từ Android Emulator & xung đột cổng PostgreSQL
- **Android Emulator:** Sửa `MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` trong `.env` trước khi chạy Spring Boot để chữ ký AWS SigV4 trong Presigned URL khớp host `10.0.2.2:9000`.
- **Trùng cổng `5432` trên Windows:** Nếu máy đã cài sẵn PostgreSQL local chiếm cổng `5432`, đổi `POSTGRES_PORT=5433` trong `.env` rồi chạy lại `docker compose up -d`.

## 3. Chạy Automated Tests (H2 in-memory, không cần Docker)

```powershell
cd backend
.\mvnw.cmd test
```
