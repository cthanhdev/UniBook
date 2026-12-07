# UniBook Backend LAB (`Spring Boot 3.4.3 + PostgreSQL 16 + MinIO`)

Backend phục vụ thực hành **LAB cục bộ** cho hệ thống **UniBook Campus Exchange** (hoàn thiện đầy đủ **Phase 1 → Phase 7**, `36` REST endpoints), tuân thủ đặc tả tại [`docs/backend/LAB-BACKEND-SPEC.md`](../docs/backend/LAB-BACKEND-SPEC.md).

## 1. Yêu cầu môi trường

- **Java 21 LTS** (không cần cài Maven sẵn — dự án dùng kèm Maven Wrapper `mvnw` / `mvnw.cmd`).
- **Docker Desktop / Docker Engine** (chạy `2` container trong `docker-compose.yml`: `postgres:16-alpine` và `cgr.dev/chainguard/minio:latest`).

## 2. Khởi chạy Backend (3 bước)

**Windows (PowerShell):**
```powershell
cd backend
Copy-Item .env.example .env
docker compose up -d
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"
```

**macOS / Linux:**
```sh
cd backend
cp .env.example .env
docker compose up -d
./mvnw spring-boot:run -Dspring-boot.run.profiles=lab
```

Khi khởi động thành công:
- **Swagger UI:** http://localhost:8080/swagger-ui.html
- **Health Check:** http://localhost:8080/api/v1/health
- **MinIO Console:** http://localhost:9001 *(user/pass mặc định nằm trong `.env.example`, Spring Boot tự tạo `unibook-public` & `unibook-private` lúc startup)*

## 3. Biến môi trường & Lưu ý cấu hình `.env`

| Biến | Mặc định (`.env.example`) | Ghi chú khi chạy thực tế |
| :--- | :--- | :--- |
| `SERVER_PORT` | `8080` | Cổng HTTP Spring Boot REST API |
| `POSTGRES_PORT` | `5432` | Nếu Windows đã cài sẵn PostgreSQL local chiếm `5432`, đổi sang `5433` rồi chạy lại `docker compose up -d` |
| `MINIO_INTERNAL_ENDPOINT` | `http://localhost:9000` | Endpoint nội bộ để Spring Boot kiểm tra/tạo bucket |
| `MINIO_PUBLIC_ENDPOINT` | `http://localhost:9000` | Đặt `http://10.0.2.2:9000` khi test upload từ **Android Emulator** để chữ ký AWS SigV4 không bị lệch host; giữ `http://localhost:9000` khi test từ Swagger/Web/Desktop |
| `OTP_RESEND_COOLDOWN_SECONDS` | `119` | Cooldown gửi lại mã OTP (chỉ đặt `0` trong automated test) |
| `JWT_SECRET` | Dev secret `>= 32` bytes | Đổi bí mật mạnh hơn khi dùng ngoài môi trường LAB cá nhân |

## 4. Dữ liệu mẫu (`DataSeeder`) & Công cụ Kiểm thử Thủ công

`DataSeeder` nạp tự động idempotent khi khởi động:
- **4 trường đại học** (`hcmut`, `hcmus`, `uit`, `hust`), **3 cơ sở** (`cs1`, `cs2`, `new_campus`), **7 học phần** (`CO2003`, `MT2013`, `MT1005`, `CO2007`, `MI1111`, `PH1003`, `CO3005`).
- **3 tài khoản sinh viên mẫu:**
  - `minhanh@hcmut.edu.vn` / MSSV `2210482` *(đã xác minh, kèm sẵn sách đang bán, `MT1005` có `hasActiveDeal=true` để test `409`, yêu thích & đánh giá)*
  - `quochuy@hcmut.edu.vn` / MSSV `2110889` *(đã xác minh)*
  - `baongoc@hcmut.edu.vn` / MSSV `2310114` *(chưa xác minh — dùng test cổng `403 AUTH_403_UNVERIFIED` & luồng nộp thẻ SV)*
- **OTP & Duyệt Thẻ SV ở profile `lab`:**
  - `POST /api/v1/auth/otp/request` in mã OTP 6 số ra terminal và trả về trường `devOtpCode` trong response JSON.
  - `DevLabController` bật theo `unibook.lab.dev-endpoints-enabled=true`: `GET /api/v1/dev/verification/id-card/pending` và `POST /api/v1/dev/verification/id-card/{submissionId}/decision` (`APPROVED` / `REJECTED`).
- **Smoke-test `.http` files (`backend/http/`):**
  - `phase1-smoke.http`, `phase2-auth.http`, `phase3-id-card.http`, `phase4-discovery.http`, `phase5-book-fav.http`, `phase6-listing-minio.http`, `phase7-storefront-profile.http`.

## 5. Chạy Automated Tests (H2 in-memory, không cần Docker)

```powershell
# Windows PowerShell
cd backend
.\mvnw.cmd test
```

```sh
# macOS / Linux
cd backend
./mvnw test
```

Kết quả mong đợi: **`Tests run: 36, Failures: 0, Errors: 0, Skipped: 0`** trên đủ `9` test classes (`Phase0To5AuditRegressionTest`, `Phase1CatalogAndErrorTest`, `Phase2AuthOtpJwtTest`, `Phase2OtpCooldownRegressionTest`, `Phase3IdCardVerificationTest`, `Phase4DiscoverySearchTest`, `Phase5BookDetailFavoriteTest`, `Phase6ListingWizardMinioTest`, `Phase7StorefrontProfileTest`).
