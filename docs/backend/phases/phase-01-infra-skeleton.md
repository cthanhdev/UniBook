# Phase 1 — Hạ tầng Docker (`PostgreSQL` + `MinIO`) & Spring Boot Maven Skeleton

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Quy tắc cứng:** Chỉ làm đúng Phase 1 trên nhánh riêng tách từ `develop`. Pass toàn bộ Verification Gate rồi **dừng hoàn toàn** (để working tree unstaged) chờ review trước khi sang Phase 2.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#32`
- **Nhánh Git:** `feat/be-lab-p1-infra-skeleton` *(tạo từ `develop`: `git checkout -b feat/be-lab-p1-infra-skeleton develop`)*
- **Mục tiêu LAB:**
  - Khởi tạo dự án **Spring Boot 3.4.3 (Java 21 LTS)** sử dụng **Maven Wrapper (`mvnw`/`mvnw.cmd`)** theo kiến trúc **Layered**.
  - Thiết lập Docker Compose gọn nhẹ gồm đúng **2 containers** (`postgres:16-alpine` + `cgr.dev/chainguard/minio:latest`), tự động tạo 2 bucket `unibook-public` (policy public-read) và `unibook-private` khi app khởi động.
  - Cấu hình `GlobalExceptionHandler` theo đúng chuẩn JSON Error Envelope của [`mock_exceptions.dart`](../../../mobile/lib/core/network/mock_exceptions.dart), bật OpenAPI / Swagger UI (`/swagger-ui.html`), cấu hình CORS, tạo `3` Entity danh mục đầu tiên và nạp dữ liệu chuẩn qua `DataSeeder`.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 1`) | Out-of-Scope (Để các Phase sau / Không làm) |
| :--- | :--- |
| `backend/docker-compose.yml` (`postgres:16-alpine`, `cgr.dev/chainguard/minio:latest`) & `.env.example` | Không dùng Redis, Flyway, Testcontainers, Pingora, Nginx |
| `backend/pom.xml`, `mvnw`, `mvnw.cmd`, `.mvn/wrapper/maven-wrapper.properties` | Chưa cài Spring Security JWT chặn route (`Phase 2`) |
| `application.yml`, `application-lab.yml`, `application-test.yml` (H2 PostgreSQL mode) | Chưa có Entity `User`, `OtpChallenge`, `Listing` (`Phase 2+`) |
| `MinioProperties`, `MinioConfig`, `MinioStorageService` (auto-create 2 bucket + public-read policy cho `unibook-public`) | Chưa có Presigned PUT/GET cho Thẻ SV hoặc ảnh sách (`Phase 3`, `6`) |
| `ApiException`, `ApiErrorResponse`, `GlobalExceptionHandler` | Chưa có sửa mã Flutter `mobile/` (`Phase 8`, `9`) |
| `OpenApiConfig`, `CorsConfig` | |
| `3` JPA Entities (`University`, `Campus`, `Course`) + `DataSeeder` idempotent | |
| `4` GET endpoints công khai (`health`, `universities`, `campuses`, `universities/{id}/courses`) | |

---

## 3. Entity & DB Delta (`3` JPA Entities)

### 3.1. `universities` (`University.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `VARCHAR(32)` | `PK` | `'hcmut'`, `'hcmus'`, `'uit'`, `'hust'` |
| `name` | `VARCHAR(160)` | `NOT NULL` | `'ĐH Bách Khoa - ĐHQG TP.HCM'`... |
| `short_code` | `VARCHAR(24)` | `NOT NULL` | `'HCMUT'`, `'HCMUS'`, `'UIT'`, `'HUST'` |
| `allowed_email_domain` | `VARCHAR(80)` | `NOT NULL` | `'hcmut.edu.vn'`... |
| `is_supported` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | `true` |

### 3.2. `campuses` (`Campus.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `VARCHAR(32)` | `PK` | `'cs1'`, `'cs2'`, `'new_campus'` |
| `university_id` | `VARCHAR(32)` | `FK -> universities.id`, `INDEX` | `'hcmut'` |
| `short_label` | `VARCHAR(48)` | `NOT NULL` | `'Cơ sở 1'`, `'Cơ sở 2'`, `'Cơ sở mới'` |
| `full_name` | `VARCHAR(160)` | `NOT NULL` | `'Cơ sở 1 — Lý Thường Kiệt'`, `'Cơ sở 2 — Dĩ An'`, `'Cơ sở Mới (Đang mở rộng)'` |
| `is_new_launch_empty` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | `true` cho `'new_campus'` (`03-06`) |

### 3.3. `courses` (`Course.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `code` | `VARCHAR(16)` | `PK` | `'CO2003'`, `'MT2013'`, `'MT1005'`, `'CO2007'`, `'PH1003'`, `'CO3005'` |
| `university_id` | `VARCHAR(32)` | `FK -> universities.id`, `INDEX` | `'hcmut'` |
| `name` | `VARCHAR(160)` | `NOT NULL` | Tên môn học khớp `mobile/` |
| `credits` | `INTEGER` | `NOT NULL` | Số tín chỉ (`3`, `4`) |
| `semester_label` | `VARCHAR(64)` | `NOT NULL` | `'Kỳ 2 (2026–2027)'` |
| `min_price_vnd` | `INTEGER` | `NOT NULL` | Giá sàn gợi ý (`Phase 6` dùng lại) |
| `max_price_vnd` | `INTEGER` | `NOT NULL` | Giá trần gợi ý |
| `suggested_price_vnd` | `INTEGER` | `NOT NULL` | Giá đề xuất trung vị |

### Seed Baseline (`DataSeeder`)

Kiểm tra `repository.count() == 0` trước khi insert để bảo đảm **idempotent** khi restart Spring Boot với `ddl-auto=update`.

---

## 4. Exact API Contracts

### 4.1. `GET /api/v1/health`

- **Auth:** Public
- **Response `200 OK`:**
  ```json
  {
    "status": "UP",
    "profile": "lab",
    "storageReady": true
  }
  ```

### 4.2. `GET /api/v1/universities` (`M-AUTH-01`)

- **Auth:** Public
- **Response `200 OK`:**
  ```json
  [
    {
      "id": "hcmut",
      "name": "ĐH Bách Khoa - ĐHQG TP.HCM",
      "shortCode": "HCMUT",
      "allowedEmailDomain": "hcmut.edu.vn",
      "isSupported": true
    },
    {
      "id": "hcmus",
      "name": "ĐH Khoa học Tự nhiên - ĐHQG TP.HCM",
      "shortCode": "HCMUS",
      "allowedEmailDomain": "hcmus.edu.vn",
      "isSupported": true
    }
  ]
  ```

### 4.3. `GET /api/v1/campuses` (`M-DISC-01`)

- **Auth:** Public (tùy chọn query `?universityId=hcmut`)
- **Response `200 OK`:**
  ```json
  [
    { "id": "all", "shortLabel": "Tất cả cơ sở", "fullName": "Toàn trường", "isNewLaunchEmpty": false },
    { "id": "cs1", "shortLabel": "Cơ sở 1", "fullName": "Cơ sở 1 — Lý Thường Kiệt", "isNewLaunchEmpty": false },
    { "id": "cs2", "shortLabel": "Cơ sở 2", "fullName": "Cơ sở 2 — Dĩ An", "isNewLaunchEmpty": false },
    { "id": "new_campus", "shortLabel": "Cơ sở mới", "fullName": "Cơ sở Mới (0 sách)", "isNewLaunchEmpty": true }
  ]
  ```

### 4.4. `GET /api/v1/universities/{universityId}/courses` (`M-AUTH-08`)

- **Auth:** Public
- **Response `200 OK`:**
  ```json
  [
    {
      "code": "CO2003",
      "name": "Cấu trúc dữ liệu & Giải thuật",
      "credits": 4,
      "semesterLabel": "Kỳ 2 (2026–2027)",
      "matchedListingsCount": 0
    }
  ]
  ```
- **Error Case — `universityId` không tồn tại (`404`):**
  ```json
  {
    "code": "RESOURCE_404_NOT_FOUND",
    "message": "Không tìm thấy trường đại học.",
    "status": 404,
    "fieldErrors": null,
    "retryAfterSeconds": null,
    "resourceId": "unknown-id",
    "timestamp": "2026-12-03T10:00:00Z"
  }
  ```

---

## 5. Step-by-step Mermaid Flow

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant DC as Docker Compose (PG + MinIO)
    participant SB as Spring Boot (:8080, profile=lab)

    Dev->>DC: docker compose up -d
    DC-->>Dev: postgres healthy (:5432), minio healthy (:9000/:9001)
    Dev->>SB: .\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"
    SB->>DC: Hibernate ddl-auto=update tạo bảng universities/campuses/courses
    SB->>DC: MinioStorageService.ensureBucketsExist() -> tạo unibook-public (public-read) & unibook-private
    SB->>DC: DataSeeder kiểm tra count()==0 rồi nạp 4 trường, 3 cơ sở, 6 môn
    Dev->>SB: GET /swagger-ui.html & GET /api/v1/universities
    SB-->>Dev: 200 OK (JSON khớp CampusOption / UniversityOption / CourseOption)
```

---

## 6. Exact File List & Suggested Micro-commits

### Danh sách File (`[NEW]`)

- `backend/docker-compose.yml`
- `backend/.env.example`
- `backend/README.md`
- `backend/pom.xml`
- `backend/mvnw`, `backend/mvnw.cmd`, `backend/.mvn/wrapper/maven-wrapper.properties`
- `backend/http/phase1-smoke.http`
- `backend/src/main/resources/application.yml`
- `backend/src/main/resources/application-lab.yml`
- `backend/src/main/java/com/unibook/lab/UniBookLabApplication.java`
- `backend/src/main/java/com/unibook/lab/config/{MinioProperties.java,MinioConfig.java,OpenApiConfig.java,CorsConfig.java}`
- `backend/src/main/java/com/unibook/lab/exception/{ApiException.java,ApiErrorResponse.java,GlobalExceptionHandler.java}`
- `backend/src/main/java/com/unibook/lab/entity/{University.java,Campus.java,Course.java}`
- `backend/src/main/java/com/unibook/lab/repository/{UniversityRepository.java,CampusRepository.java,CourseRepository.java}`
- `backend/src/main/java/com/unibook/lab/dto/catalog/{UniversityDto.java,CampusDto.java,CourseOptionDto.java}`
- `backend/src/main/java/com/unibook/lab/service/{MinioStorageService.java,CatalogService.java}`
- `backend/src/main/java/com/unibook/lab/controller/{HealthController.java,CatalogController.java}`
- `backend/src/main/java/com/unibook/lab/seed/DataSeeder.java`
- `backend/src/test/resources/application-test.yml`
- `backend/src/test/java/com/unibook/lab/Phase1CatalogAndErrorTest.java`

### Suggested Micro-commits (sau khi review)

1. `chore(backend): add docker-compose for postgres 16 and minio with env template`
2. `build(backend): initialize spring boot 3.4 maven wrapper skeleton and configs`
3. `feat(backend): add GlobalExceptionHandler, MinIO bucket bootstrap, catalog entities and DataSeeder`
4. `test(backend): add H2 integration test and phase1 smoke http requests`

---

## 7. Automated & Manual Verification Gate

- **Automated Test (`H2 in-memory`, không cần Docker):**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass `Phase1CatalogAndErrorTest`: context load sạch, `DataSeeder` chạy idempotent không trùng khóa, `GET /api/v1/universities` trả `4` trường, `GET /api/v1/campuses` trả đủ `all/cs1/cs2/new_campus`, `GET /api/v1/universities/unknown/courses` trả `404` đúng schema `RESOURCE_404_NOT_FOUND`.
- **Manual Smoke Check (Docker + Spring Boot `lab`):**
  1. `cd backend && docker compose up -d` → `docker compose ps` cho thấy `postgres` và `minio` đều `healthy`.
  2. `.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"` → không lỗi khởi động.
  3. Mở `http://localhost:8080/swagger-ui.html` và chạy `backend/http/phase1-smoke.http` → `GET /api/v1/health` trả `storageReady: true`.
  4. Mở MinIO Console `http://localhost:9001` → thấy đủ 2 bucket `unibook-public` và `unibook-private`.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, giữ nguyên file unstaged chờ review/duyệt trước khi chuyển sang `Phase 2`.
