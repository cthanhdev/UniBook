# UniBook Backend LAB — Single Source of Truth (`LAB-BACKEND-SPEC.md`)

> **Trạng thái:** Accepted LAB Baseline (Spring Boot `3.4.3` • Java `21` LTS • PostgreSQL `16` • MinIO • Flutter Hybrid)  
> **ADR tham chiếu:** [`docs/adr/0002-backend-lab-spring-postgres-minio.md`](../adr/0002-backend-lab-spring-postgres-minio.md) · [`docs/adr/0001-production-stack-android-first-portable.md`](../adr/0001-production-stack-android-first-portable.md)  
> **Hợp đồng FE:** [`docs/api/FE-MOCK-TO-BE-CONTRACT.md`](../api/FE-MOCK-TO-BE-CONTRACT.md) · [`mobile/lib/core/network/mock_exceptions.dart`](../../mobile/lib/core/network/mock_exceptions.dart)

---

## 1. Architecture Overview

UniBook Backend LAB được thiết kế theo mô hình **Modular Monolith Layered** trên **Spring Boot 3.4.3 (Java 21 LTS, Maven Wrapper)** kết hợp **2 container Docker duy nhất (`postgres:16-alpine` + `cgr.dev/chainguard/minio:latest`)** và chế độ **Flutter Hybrid Mode** ở tầng client (`mobile/`):

- **6 cụm lõi nối Backend thật (`useMockApi: false`):** `splash`, `auth`, `discovery`, `book_detail`, `listing_wizard`, `profile_storefront`.
- **4 cụm ngoài phạm vi LAB giữ nguyên Mock:** `safe_chat`, `handover`, `safety`, `settings_notifications` (không chạy WebSocket/STOMP, không sập app khi điều hướng).
- **10 Phase thực thi tuần tự (`Phase 0 → Phase 9`), mỗi Phase = 1 nhánh Git tách từ `develop` + Hard Stop Gate** sau khi chạy pass automated & manual verification.

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile (Hybrid Mode - mobile/)"]
        RealFE["6 Remote*Repository via Dio + FlutterSecureStorage"]
        MockFE["4 Mock*Repository giữ nguyên ngoài phạm vi LAB"]
    end

    subgraph App["Spring Boot 3.4.3 — Java 21 (:8080, Layered Maven)"]
        Sec["SecurityConfig + JwtAuthenticationFilter"]
        Ctrl["REST Controllers + OpenAPI/Swagger UI"]
        Svc["Services + GlobalExceptionHandler"]
        Jpa["Spring Data JPA + DataSeeder"]
        Sec --> Ctrl --> Svc --> Jpa
    end

    subgraph Infra["Docker Compose (2 containers)"]
        PG[("PostgreSQL 16 (:5432)")]
        MinIO[("MinIO S3 (:9000 / Console :9001)")]
    end

    RealFE -- "REST JSON + Bearer JWT" --> Sec
    RealFE -- "Direct Presigned PUT (timeout 15s)" --> MinIO
    Jpa -- "JPA/Hibernate" --> PG
    Svc -- "MinIO SDK SigV4 Presign" --> MinIO
```

### Cấu trúc Package `backend/` (`com.unibook.lab`)

```text
backend/
├── docker-compose.yml
├── .env.example
├── pom.xml
├── mvnw / mvnw.cmd
├── http/                          # Bộ REST requests kiểm thử thủ công (.http)
└── src/
    ├── main/
    │   ├── java/com/unibook/lab/
    │   │   ├── UniBookLabApplication.java
    │   │   ├── config/            # MinioProperties, MinioConfig, OpenApiConfig, CorsConfig
    │   │   ├── security/          # JwtProperties, JwtService, AuthenticatedUser, JwtAuthenticationFilter, SecurityConfig
    │   │   ├── exception/         # ApiException, ApiErrorResponse, GlobalExceptionHandler
    │   │   ├── entity/            # 13 JPA Entities + Enums
    │   │   ├── repository/        # Spring Data JPA Repositories + ListingSpecifications
    │   │   ├── dto/               # catalog, auth, verification, discovery, book, media, listing, profile
    │   │   ├── service/           # Business logic + MinioStorageService
    │   │   ├── controller/        # 10 REST Controllers
    │   │   └── seed/              # Idempotent Java DataSeeder
    │   └── resources/
    │       ├── application.yml
    │       └── application-lab.yml
    └── test/
        ├── resources/application-test.yml   # H2 in-memory (PostgreSQL mode)
        └── java/com/unibook/lab/Phase1..7*Test.java
```

---

## 2. Kept vs Cut Decision Table

| Thành phần | Chốt cho LAB (`Kept`) | Cắt bỏ hoàn toàn (`Cut`) |
| :--- | :--- | :--- |
| **Runtime & Build** | Spring Boot `3.4.3` (Java `21` LTS), **Maven Wrapper (`mvnw`/`mvnw.cmd`)**, kiến trúc **Layered** | Pingora Rust LB, Multi-replica, Nginx, Gradle |
| **Database & Migration** | **1 container `postgres:16-alpine`**, JPA `ddl-auto=update`, Java `DataSeeder` idempotent | Redis, Flyway, ShedLock, bảng `idempotency_keys` |
| **Object Storage** | **1 container `cgr.dev/chainguard/minio:latest`** (`unibook-public` public-read & `unibook-private`), tách `MINIO_INTERNAL_ENDPOINT` & `MINIO_PUBLIC_ENDPOINT` trong `.env` | MinIO Cluster, Shared Volume HMAC |
| **Auth, OTP & KYC** | JWT `Access (30m)` + `Refresh (7d)` lưu bảng `user_sessions`; OTP 6 số lưu bảng `otp_challenges`, in log + trả `devOtpCode` (profile `lab`), lockout `5` lần → `429 (15:00)`, Dev Swagger API duyệt/từ chối Thẻ SV | SMTP thật, FCM Push, Python OCR, Web Admin UI |
| **Testing** | **Spring Boot Test + H2 in-memory** (`.\mvnw.cmd test`) + Swagger UI + `backend/http/*.http` | Testcontainers |
| **Flutter (`mobile/`)** | **Hybrid Mode**: `Dio` + `flutter_secure_storage` nối **6 cụm lõi** (`splash`, `auth`, `discovery`, `book_detail`, `listing_wizard`, `profile_storefront`) | WebSocket/STOMP, Drift SQLite offline, nối 4 cụm ngoài LAB (`safe_chat`, `handover`, `safety`, `settings_notifications`) |

---

## 3. Unified JSON Error Envelope (`GlobalExceptionHandler`)

Mọi lỗi `4xx`/`5xx` từ Backend LAB trả về đúng **1 schema JSON duy nhất** (`ApiErrorResponse`), ánh xạ `1–1` với các lớp con của `AppApiException` trong [`mobile/lib/core/network/mock_exceptions.dart`](../../mobile/lib/core/network/mock_exceptions.dart):

```json
{
  "code": "VALIDATION_ERROR",
  "message": "Thông tin nhập chưa hợp lệ. Vui lòng kiểm tra lại.",
  "status": 422,
  "fieldErrors": {
    "email": "Email phải kết thúc bằng @hcmut.edu.vn"
  },
  "retryAfterSeconds": null,
  "resourceId": null,
  "timestamp": "2026-12-03T10:15:30Z"
}
```

| HTTP Status | `code` (BE Envelope) | Flutter `AppApiException` Subclass | Điều kiện kích hoạt |
| :---: | :--- | :--- | :--- |
| `401` | `AUTH_401_EXPIRED` | `SessionExpired401Exception` | Thiếu JWT trên route bắt buộc, JWT hết hạn/sai chữ ký, hoặc `refreshToken` đã bị `revoked`/`expired` |
| `403` | `AUTH_403_UNVERIFIED` | `Unverified403Exception` | Tài khoản `verified=false` gọi API Verified Student Gate (`presign`, `POST /listings`), hoặc không phải chủ sở hữu tin đăng (`PATCH/DELETE/restore`) |
| `404` | `RESOURCE_404_NOT_FOUND` | `NotFound404Exception` | Không tìm thấy `universityId`, `listingId`, `userId`, hoặc `listing.status == TRASH` / `DRAFT` (kèm `resourceId`) |
| `409` | `CONFLICT_409` | `Conflict409Exception` | Xóa mềm tin đăng có `hasActiveDeal == true` (`RB-05`), hoặc xung đột trạng thái giao dịch |
| `422` | `VALIDATION_ERROR` | `ValidationApiException` | Bean Validation `@Valid`, sai domain `.edu.vn`, MSSV `< 5` ký tự, OTP sai/hết hạn/đã hủy, sai `contentType`, lỗi rule `SELL`/`SWAP`/`FREEBIE`, sai `confirmCourseCode` (kèm `fieldErrors`) |
| `429` | `RATE_LIMIT_LOCKED` | `RateLimitLockedException` | Nhập sai OTP 5 lần → khóa `15` phút (trả kèm `retryAfterSeconds: 900`) |
| *(Client `408`)* | `TIMEOUT_15S` | `Timeout15sException` | Upload ảnh hoặc gọi API vượt ngưỡng cứng `15s` phía Flutter `Dio` |
| *(Client `null`)* | `NETWORK_OFFLINE` | `OfflineException` | Lỗi socket / mất kết nối mạng trên Flutter `Dio` |

---

## 4. Complete 13 JPA Entity Schema Table

| # | Entity Class | Bảng DB | Phase | PK | Foreign Keys | Unique & Indexes | Seed Baseline (`DataSeeder`) |
| :-: | :--- | :--- | :-: | :--- | :--- | :--- | :--- |
| **1** | `University` | `universities` | P1 | `id` (`VARCHAR(32)`) | — | `PK(id)`, `idx_univ_supported` | `4` trường: `hcmut`, `hcmus`, `uit`, `hust` |
| **2** | `Campus` | `campuses` | P1 | `id` (`VARCHAR(32)`) | `university_id -> universities.id` | `PK(id)`, `idx_campus_univ` | `3` cơ sở: `cs1`, `cs2`, `new_campus` (cùng filter `all` phía API) |
| **3** | `Course` | `courses` | P1 | `code` (`VARCHAR(16)`) | `university_id -> universities.id` | `PK(code)`, `idx_course_univ` | `6` môn: `CO2003`, `MT2013`, `MT1005`, `CO2007`, `PH1003`, `CO3005` |
| **4** | `User` | `users` | P2 | `id` (`UUID`) | `university_id -> universities.id`, `preferred_campus_id -> campuses.id` | `UNIQUE(email)`, `UNIQUE(university_id, mssv)` | `3` SV mẫu: `minhanh@hcmut.edu.vn` (`K22`), `quochuy@hcmut.edu.vn` (`K21`), `baongoc@hcmut.edu.vn` (`K23`, `verified=false` để test Gate `403`) |
| **5** | `UserSession` | `user_sessions` | P2 | `id` (`UUID`) | `user_id -> users.id` | `UNIQUE(refresh_token_hash)`, `idx_session_user` | Tạo động khi verify OTP / submit Thẻ SV |
| **6** | `OtpChallenge` | `otp_challenges` | P2 | `id` (`UUID`) | `university_id -> universities.id` | `idx_otp_email_created` | Tạo động khi request OTP (`6` số, TTL `300s`, max `5` attempts, lock `900s`) |
| **7** | `UserNextSemesterCourse` | `user_next_semester_courses` | P2 | `id` (`BIGINT IDENTITY`) | `user_id -> users.id`, `course_code -> courses.code` | `UNIQUE(user_id, course_code)` | Gắn sẵn `CO2003`, `MT2013`, `MT1005` cho `minhanh` |
| **8** | `IdCardSubmission` | `id_card_submissions` | P3 | `id` (`UUID`) | `user_id -> users.id`, `university_id -> universities.id` | `idx_idcard_user_status` | Tạo động qua Presign + Submit (`PENDING_24H` / `APPROVED` / `REJECTED` / `CANCELLED`) |
| **9** | `Listing` | `listings` | P4 | `id` (`UUID`) | `seller_id -> users.id`, `campus_id -> campuses.id` | `idx_listing_status_hidden_campus`, `idx_listing_course` | `9` giáo trình chuẩn (`CO2003`, `MT2013`, `MT1005`, `CO2007`; đủ `SELL`/`SWAP`/`FREEBIE`, `cs1`/`cs2`, `1` `SOLD`, và ở P7 thêm `1` `hasActiveDeal=true`) |
| **10** | `ListingImage` | `listing_images` | P4 | `id` (`UUID`) | `listing_id -> listings.id` | `idx_limg_listing_sort` | Highlight pages + Cover cho `9` sách mẫu (`Tr. Bìa`, `Tr. 48`, `Tr. 112`...) |
| **11** | `CourseAlert` | `course_alerts` | P4 | `id` (`BIGINT IDENTITY`) | `user_id -> users.id` | `UNIQUE(user_id, course_code)` | Tạo động khi user bấm đăng ký theo dõi môn (`M-DISC-04`) |
| **12** | `Favorite` | `favorites` | P5 | `id` (`BIGINT IDENTITY`) | `user_id -> users.id`, `listing_id -> listings.id` | `UNIQUE(user_id, listing_id)` | Seed `2` tim mẫu cho `minhanh` |
| **13** | `Review` | `reviews` | P7 | `id` (`UUID`) | `target_user_id -> users.id` | `idx_review_target_created` | `8` reviews mẫu cho `quochuy` & `minhanh` (đủ seller/buyer/swap, 4★ & 5★) |

### Chi tiết các cột trọng yếu & Enum

- **`ListingMode`:** `SELL`, `SWAP`, `FREEBIE`
- **`ListingStatus`:** `ACTIVE`, `DRAFT`, `SOLD`, `TRASH`
- **`IdCardStatus`:** `NONE`, `PENDING_24H`, `REJECTED`, `APPROVED`, `CANCELLED`
- **`OtpMode`:** `REGISTER`, `SIGN_IN`, `REAUTH`
- **Các cột JSON trên `Listing` & `IdCardSubmission`:** Lưu dạng `TEXT` chứa JSON array serialized (`highlight_tags_json`, `handoff_spots_json`, `rejection_tips_json`) để tương thích `100%` giữa **PostgreSQL 16** (`lab`) và **H2** (`test`) mà không cần dialect JSONB riêng.

---

## 5. Complete REST API Index (Grouped by Controller)

> Tổng cộng **36 logical REST operations** (tương ứng **47 concrete HTTP endpoints** across `10` Controllers, đáp ứng toàn bộ `25` Mock-IDs trong phạm vi BE LAB). Chi tiết JSON Request/Response nằm trong từng file `docs/backend/phases/phase-01..07*.md`.

### 5.1. `HealthController` & `CatalogController` (`Phase 1` + `Phase 6`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 1 | `GET /api/v1/health` | P1 | — | Public | Health check app, profile `lab` & `storageReady` MinIO |
| 2 | `GET /api/v1/universities` | P1 | `M-AUTH-01` | Public | Danh sách trường đại học & `.edu.vn` domain |
| 3 | `GET /api/v1/campuses` | P1 | `M-DISC-01` | Public | Danh sách cơ sở (`all`, `cs1`, `cs2`, `new_campus`) |
| 4 | `GET /api/v1/universities/{universityId}/courses` | P1/P4 | `M-AUTH-08` | Public | Danh sách môn học + `matchedListingsCount` |
| 5 | `GET /api/v1/courses/{courseCode}/price-guide` | P6 | `M-LIST-01` | Public | Khung giá gợi ý (`minVnd`, `maxVnd`, `suggestedVnd`, `demandCount`) |

### 5.2. `AuthController` (`Phase 2`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 6 | `POST /api/v1/auth/otp/request` | P2 | `M-AUTH-02` | Public | Tạo `OtpChallenge` 6 số (trả `devOtpCode` ở profile `lab`) |
| 7 | `POST /api/v1/auth/otp/verify` | P2 | `M-AUTH-03` | Public | Xác thực OTP → cấp `accessToken` (`30m`) + `refreshToken` (`7d`) |
| 8 | `DELETE /api/v1/auth/otp/{otpSessionId}` | P2 | `M-AUTH-05` | Public | Hủy hiệu lực OTP cũ khi đổi email/MSSV (`RB-08`) |
| 9 | `POST /api/v1/auth/reauth` | P2 | `M-AUTH-04` | Public | Tái xác thực tại chỗ sau `401` (`02-12`) |
| 10 | `GET /api/v1/auth/otp/lockout-status` | P2 | `M-AUTH-04` | Public | Trạng thái khóa `15:00` & `attemptsRemaining` |
| 11 | `POST /api/v1/auth/refresh` | P2 | `M-AUTH-03` | Public | Đổi `refreshToken` hợp lệ lấy `accessToken` mới |
| 12 | `GET /api/v1/auth/me` | P2 | `M-APP-01` | Optional JWT | Bootstrap session (`FIRST_LAUNCH` vs `AUTHENTICATED`) |
| 13 | `PATCH /api/v1/students/me/preferences` | P2 | `M-APP-01` | JWT | Cập nhật onboarding, notification permission, preferred campus |
| 14 | `GET /api/v1/auth/sessions` | P2 | `M-SETT-04` | JWT | Danh sách phiên thiết bị đang hoạt động |
| 15 | `DELETE /api/v1/auth/sessions/{sessionId}` | P2 | `M-SETT-04` | JWT | Thu hồi 1 phiên thiết bị |
| 16 | `DELETE /api/v1/auth/sessions/others` | P2 | `M-SETT-04` | JWT | Thu hồi mọi phiên thiết bị khác trừ phiên hiện tại |

### 5.3. `VerificationController` & `DevLabController` (`Phase 3`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 17 | `POST /api/v1/verification/id-card/presign` | P3 | `M-AUTH-06` | Optional JWT | Xin Presigned PUT URL lên MinIO `unibook-private` |
| 18 | `POST /api/v1/verification/id-card` | P3 | `M-AUTH-06` | Optional JWT | Submit metadata Thẻ SV → `PENDING_24H` + cấp JWT `verified=false` |
| 19 | `GET /api/v1/verification/id-card/status` | P3 | `M-AUTH-06` | JWT | Trạng thái duyệt Thẻ SV hiện tại (hoặc `204`) |
| 20 | `DELETE /api/v1/verification/id-card/{submissionId}` | P3 | `M-AUTH-07` | JWT | Hủy đơn `PENDING_24H` & xóa object MinIO (hoặc `ALREADY_APPROVED`) |
| 21 | `GET /api/v1/me/capabilities` | P3 | `M-AUTH-08` | Optional JWT | Quyền hiện tại (`isVerified`, `canPostListing`, `canChatOrMeetup`) |
| 22 | `GET /api/v1/me/next-semester-courses` | P3 | `M-PROF-05` | JWT | Đọc danh sách môn kỳ tới & cài đặt thông báo |
| 23 | `PUT /api/v1/me/next-semester-courses` | P3 | `M-AUTH-08`, `M-PROF-05` | JWT | Lưu danh sách môn kỳ tới (`Zero Cold Start`) |
| 24 | `GET /api/v1/dev/verification/id-card/pending` | P3 | *(LAB Dev)* | Dev Flag (`lab`) | Xem đơn `PENDING_24H` kèm `previewUrl` MinIO 5 phút |
| 25 | `POST /api/v1/dev/verification/id-card/{submissionId}/decision` | P3 | *(LAB Dev)* | Dev Flag (`lab`) | Duyệt `APPROVED` (mở khóa `403`) hoặc `REJECTED` (gắn 3 mẹo) |

### 5.4. `DiscoveryController` (`Phase 4`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 26 | `GET /api/v1/listings/feed` | P4 | `M-DISC-01` | Optional JWT | Home Explore Feed theo `campusId`, `quickChip`, phân trang |
| 27 | `GET /api/v1/listings/search/count` | P4 | `M-DISC-02` | Public | Đếm kết quả xem trước (`Confirm-by-preview`) dùng chung Criteria |
| 28 | `GET /api/v1/listings/search` | P4 | `M-DISC-02` | Optional JWT | Tìm kiếm & lọc đa điều kiện (`q`, `mode`, `minCondition85`, ...) |
| 29 | `GET /api/v1/recommendations/next-semester` | P4 | `M-DISC-03` | Optional JWT | Gom nhóm gợi ý theo Course Code kỳ tới |
| 30 | `POST /api/v1/alerts/courses/{courseCode}` | P4 | `M-DISC-04` | JWT | Đăng ký thông báo sách mới theo mã môn (idempotent) |
| 31 | `DELETE /api/v1/alerts/courses/{courseCode}` | P4 | `M-DISC-04` | JWT | Hủy đăng ký thông báo mã môn (idempotent) |

### 5.5. `MediaController`, `ListingController` & `FavoriteController` (`Phase 5`, `Phase 6`, `Phase 7`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 32 | `GET /api/v1/listings/{listingId}` | P5 | `M-BOOK-01` | Optional JWT | Chi tiết sách minh bạch + highlight pages + seller + `404` nếu `TRASH` |
| 33 | `GET /api/v1/listings/alternatives` | P5 | `M-BOOK-02` | Public | Gợi ý tối đa `limit` sách `ACTIVE` cùng `courseCode` |
| 34 | `PUT /api/v1/favorites/{listingId}` | P5 | `M-BOOK-03` | JWT | Thả tim idempotent → `{listingId, isFavorite: true, favoriteCount}` |
| 35 | `DELETE /api/v1/favorites/{listingId}` | P5 | `M-BOOK-03` | JWT | Bỏ thả tim idempotent → `{listingId, isFavorite: false, favoriteCount}` |
| 36 | `GET /api/v1/me/favorites` | P5 | `M-BOOK-04` | JWT | Danh sách sách đã thả tim (gồm badge `SOLD` / `REMOVED_404`) |
| 37 | `POST /api/v1/media/listings/presign` | P6 | `M-LIST-02` | JWT **Verified** | Xin tối đa 6 Presigned PUT URLs vào MinIO `unibook-public` |
| 38 | `POST /api/v1/listings` | P6 | `M-LIST-01` | JWT **Verified** | Đăng tin mới (`SELL`/`SWAP`/`FREEBIE`) + đếm `autoMatchedStudentsCount` |
| 39 | `PATCH /api/v1/listings/{listingId}` | P6 | `M-LIST-01` | JWT **Owner** | Cập nhật giá, tiêu đề, tags, ảnh tin đăng |
| 40 | `GET /api/v1/me/listings` | P7 | `M-LIST-04` | JWT | Danh sách gian hàng cá nhân (`ACTIVE`, `DRAFT`, `SOLD`, `TRASH`) |
| 41 | `PATCH /api/v1/listings/{listingId}/state` | P7 | `M-LIST-04` | JWT **Owner** | Bật/tắt `isHidden`, đánh dấu `SOLD` hoặc mở bán lại `ACTIVE` |
| 42 | `DELETE /api/v1/listings/{listingId}` | P7 | `M-LIST-04` | JWT **Owner** | Soft-Delete vào `TRASH` `30` ngày (chặn `409` nếu `hasActiveDeal`) |
| 43 | `POST /api/v1/listings/{listingId}/restore` | P7 | `M-LIST-04` | JWT **Owner** | Khôi phục tin từ `TRASH` về `ACTIVE` |
| 44 | `DELETE /api/v1/listings/{listingId}/permanent` | P7 | `M-LIST-04` | JWT **Owner** | Kiểm tra `confirmCourseCode` → xóa ảnh MinIO + xóa cứng DB (`204`) |

### 5.6. `ProfileController` (`Phase 7`)

| # | Method & Path | Phase | Mock ID | Auth / Gate | Mô tả ngắn |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 45 | `GET /api/v1/me/profile` | P7 | `M-PROF-01` | JWT | Hồ sơ cá nhân + thống kê `activeCount`, `soldCount`, `favoriteCount` |
| 46 | `GET /api/v1/users/{userId}/public-profile` | P7 | `M-PROF-02` | Public | Hồ sơ công khai người bán + `activeListings[]` + `recentReviews[]` |
| 47 | `GET /api/v1/users/{userId}/reviews` | P7 | `M-PROF-04` | Public | Toàn bộ đánh giá & breakdown (`5★/4★`, `Seller/Buyer/Swap`) |

---

## 6. Five Core Execution Flows (Mermaid)

### Flow 1 — OTP `.edu.vn` + Lockout `429` + JWT Multi-Session (`Phase 2`)

```mermaid
sequenceDiagram
    actor SV as Sinh viên (mobile/)
    participant Auth as AuthController / AuthService
    participant DB as PostgreSQL (otp_challenges, users, user_sessions)

    SV->>Auth: POST /api/v1/auth/otp/request (email, mssv, universityId)
    Auth->>DB: Check lockout 15m -> invalidate OTP cũ -> insert OtpChallenge (6 digits)
    Auth-->>SV: 200 OtpChallengeResponse (kèm devOtpCode ở profile lab)
    SV->>Auth: POST /api/v1/auth/otp/verify (sai mã 5 lần)
    Auth->>DB: failedAttempts = 5 -> lockedUntil = now + 15m
    Auth-->>SV: 429 RATE_LIMIT_LOCKED (retryAfterSeconds = 900)
    SV->>Auth: POST /api/v1/auth/otp/verify (mã đúng)
    Auth->>DB: Upsert User(verified=true) + Insert UserSession(refreshTokenHash)
    Auth-->>SV: 200 AuthTokenResponse (accessToken 30m + refreshToken 7d + student)
    SV->>Auth: DELETE /api/v1/auth/sessions/others (Bearer JWT)
    Auth->>DB: Set revokedAt = now cho mọi session khác
    Auth-->>SV: 200 OK
```

### Flow 2 — MinIO Private ID Card Upload + `403` Gate + Dev Swagger (`Phase 3`)

```mermaid
sequenceDiagram
    actor SV as Sinh viên chưa verified
    participant API as VerificationController
    participant MinIO as MinIO (unibook-private)
    participant Dev as DevLabController (Swagger)

    SV->>API: POST /api/v1/verification/id-card/presign
    API->>MinIO: Ký Presigned PUT URL (MINIO_PUBLIC_ENDPOINT, TTL 5m)
    API-->>SV: 200 (objectKey + uploadUrl)
    SV->>MinIO: HTTP PUT ảnh mặt trước đã che CCCD (timeout 15s)
    MinIO-->>SV: 200 OK
    SV->>API: POST /api/v1/verification/id-card (objectKey + MSSV)
    API-->>SV: 201 (status=PENDING_24H + JWT verified=false)
    SV->>API: POST /api/v1/listings (hoặc GET /me/capabilities)
    API-->>SV: 403 AUTH_403_UNVERIFIED (canPostListing=false)
    Dev->>API: POST /api/v1/dev/verification/id-card/{id}/decision (APPROVED)
    API-->>Dev: 200 (APPROVED, user.verified=true)
    SV->>API: GET /api/v1/me/capabilities
    API-->>SV: 200 (isVerified=true, canPostListing=true)
```

### Flow 3 — Listing Wizard + MinIO Public `15s` + Storefront `30d` Trash (`Phase 6 & 7`)

```mermaid
sequenceDiagram
    actor SV as Verified Student
    participant API as MediaController / ListingController
    participant MinIO as MinIO (unibook-public)
    participant DB as PostgreSQL

    SV->>API: POST /api/v1/media/listings/presign (<= 6 ảnh WebP)
    API->>MinIO: Ký danh sách Presigned PUT URLs
    API-->>SV: 200 (uploadUrl + publicUrl)
    SV->>MinIO: PUT ảnh song song (Dio CancelToken + timeout 15s)
    SV->>API: POST /api/v1/listings (objectKeys + SELL/SWAP/FREEBIE)
    API->>DB: Insert Listing(ACTIVE) + ListingImages + count Auto-Match
    API-->>SV: 201 (listingId + autoMatchedStudentsCount)
    SV->>API: DELETE /api/v1/listings/{id}
    alt hasActiveDeal == true
        API-->>SV: 409 CONFLICT_409
    else hasActiveDeal == false
        API->>DB: Set status=TRASH, trashExpiresAt=now+30d
        API-->>SV: 200 StorefrontListingDto
        SV->>API: DELETE /api/v1/listings/{id}/permanent (confirmCourseCode)
        API->>MinIO: deleteObject(objectKey) trong unibook-public
        API->>DB: Hard delete Listing & ListingImages
        API-->>SV: 204 No Content
    end
```

### Flow 4 — Discovery `Confirm-by-preview` + `404` Alternatives (`Phase 4 & 5`)

```mermaid
flowchart LR
    Params["Filter (q, mode, minCondition85, hasFreebie, lowHighlight, campusId)"] --> Spec["ListingSpecifications (Shared Criteria)"]
    Spec --> Preview["GET /listings/search/count -> count()"]
    Spec --> Result["GET /listings/search -> findAll()"]
    Detail["GET /listings/{id}"] --> Check{"ACTIVE hoặc SOLD?"}
    Check -- "Có" --> Book200["200 BookDetailDto (+1 viewsCount)"]
    Check -- "TRASH / Missing" --> Book404["404 RESOURCE_404_NOT_FOUND (resourceId)"]
    Book404 --> Alt["GET /listings/alternatives?courseCode=...&limit=4"]
```

### Flow 5 — Flutter Hybrid Mode + `401` Single-Flight Refresh (`Phase 8 & 9`)

```mermaid
flowchart TD
    Repo["6 Remote*Repository (useMockApi=false)"] --> Client["ApiClient (Dio + TokenStorage)"]
    Client --> Req["Gắn Bearer accessToken -> gửi API_BASE_URL"]
    Req --> Status{"HTTP Status?"}
    Status -- "2xx" --> Dto["Parse JSON -> DTO Domain"]
    Status -- "401" --> Lock["Single-Flight Refresh Lock -> POST /api/v1/auth/refresh"]
    Lock -- "OK" --> Replay["Lưu cặp token mới vào SecureStorage + Replay request 1 lần"]
    Lock -- "Fail" --> E401["Throw SessionExpired401Exception -> mở 02-12"]
    Status -- "403/404/409/422/429" --> Map["Map ApiErrorResponse -> AppApiException tương ứng"]
    Status -- "Timeout 15s / Socket" --> Net["Timeout15sException / OfflineException"]
```

---

## 7. Local LAB Startup & Android Emulator MinIO Runbook

### 7.1. Yêu cầu công cụ trên máy LAB

- **Java 21 LTS** (kiểm tra `java -version`)
- **Docker Desktop / Docker Engine** (cung cấp `docker compose`)
- **Flutter SDK** (`mobile/`) + **Android Emulator** (hoặc Windows Desktop / Chrome để test nhanh)

### 7.2. Cấu hình `MINIO_PUBLIC_ENDPOINT` (Cực kỳ quan trọng)

MinIO ký chữ ký AWS SigV4 gắn chặt với header `Host` trong URL Presigned PUT:

| Môi trường chạy Client | `API_BASE_URL` (Flutter) | `MINIO_INTERNAL_ENDPOINT` (Spring Boot) | `MINIO_PUBLIC_ENDPOINT` (URL ký cho Client) |
| :--- | :--- | :--- | :--- |
| **Swagger UI / `*.http` / Flutter Windows/Web** | `http://localhost:8080` | `http://localhost:9000` | `http://localhost:9000` |
| **Android Emulator** *(bắt buộc để `PUT` ảnh thành công)* | `http://10.0.2.2:8080` | `http://localhost:9000` | `http://10.0.2.2:9000` |

> [!IMPORTANT]
> Nếu bạn test trên **Android Emulator**, hãy đặt `MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` trong `backend/.env` rồi restart Spring Boot. Nếu để `localhost:9000`, Android Emulator sẽ gọi nhầm chính nó thay vì máy host hoặc làm sai chữ ký SigV4 khi tự đổi host!

### 7.3. Lệnh khởi động nhanh toàn hệ thống LAB

```powershell
# 1. Tạo file .env từ mẫu (chỉ làm 1 lần, không commit .env)
cd backend
Copy-Item .env.example .env

# 2. Bật 2 container Docker (PostgreSQL 16 + MinIO)
docker compose up -d
docker compose ps   # Đảm bảo postgres & minio đều Healthy

# 3. Chạy Spring Boot profile lab (:8080)
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"

# 4. Chạy bộ test H2 (không cần Docker)
.\mvnw.cmd test
```

```powershell
# 5. Chạy Flutter ở chế độ Hybrid thật (Android Emulator)
cd mobile
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Hoặc chạy Mock nguyên bản (mặc định giữ 100% widget tests pass)
flutter test
```

---

## 8. 9-Phase Execution Guides Index

| Phase | Nhánh Git (`develop ->`) | Issue | Tài liệu Đặc tả Độc lập |
| :-: | :--- | :-: | :--- |
| **1** | `feat/be-lab-p1-infra-skeleton` | `#32` | [`phases/phase-01-infra-skeleton.md`](phases/phase-01-infra-skeleton.md) |
| **2** | `feat/be-lab-p2-auth-otp-jwt` | `#33` | [`phases/phase-02-auth-otp-jwt.md`](phases/phase-02-auth-otp-jwt.md) |
| **3** | `feat/be-lab-p3-minio-id-card` | `#34` | [`phases/phase-03-minio-id-card.md`](phases/phase-03-minio-id-card.md) |
| **4** | `feat/be-lab-p4-discovery-search` | `#35` | [`phases/phase-04-discovery-search.md`](phases/phase-04-discovery-search.md) |
| **5** | `feat/be-lab-p5-book-detail-fav` | `#36` | [`phases/phase-05-book-detail-fav.md`](phases/phase-05-book-detail-fav.md) |
| **6** | `feat/be-lab-p6-listing-wizard-minio` | `#37` | [`phases/phase-06-listing-wizard-minio.md`](phases/phase-06-listing-wizard-minio.md) |
| **7** | `feat/be-lab-p7-storefront-profile` | `#38` | [`phases/phase-07-storefront-profile.md`](phases/phase-07-storefront-profile.md) |
| **8** | `feat/be-lab-p8-flutter-hybrid-c1` | `#39` | [`phases/phase-08-flutter-hybrid-c1.md`](phases/phase-08-flutter-hybrid-c1.md) |
| **9** | `feat/be-lab-p9-flutter-hybrid-c2` | `#40` | [`phases/phase-09-flutter-hybrid-c2.md`](phases/phase-09-flutter-hybrid-c2.md) |
