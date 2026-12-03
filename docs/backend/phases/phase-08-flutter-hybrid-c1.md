# Phase 8 — Tích hợp Flutter Hybrid Chặng 1 (`Dio` Core + `Splash`, `Auth`, `Discovery`)

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 4 (và các Phase 1–3) đã merge vào `develop` và backend LAB chạy ổn định ở `:8080`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 8 trên nhánh riêng tách từ `develop`. Không sửa UI Screen/Controller. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#39`
- **Nhánh Git:** `feat/be-lab-p8-flutter-hybrid-c1` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Bổ sung hạ tầng mạng thật vào `mobile/` (`dio` + `flutter_secure_storage`) gồm `ApiConfig`, `TokenStorage`, và `ApiClient` (gắn Bearer JWT, single-flight auto-refresh 1 lần khi `401`, mapping lỗi JSON Envelope 1–1 về `AppApiException`, hỗ trợ `putToPresignedUrl` timeout `15s`).
  - Triển khai `3` Remote Repositories đầu tiên: `RemoteSessionBootstrapRepository`, `RemoteAuthRepository` (kèm upload ảnh Thẻ SV lên MinIO `unibook-private`), `RemoteDiscoveryRepository`.
  - Nối công tắc `useMockApi == false` tại `3` file `*_providers.dart` trong khi giữ mặc định `USE_MOCK_API=true` để toàn bộ widget test hiện có (`180+`) vẫn pass nguyên vẹn.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 8`) | Out-of-Scope (Để Phase 9 / Ngoài LAB) |
| :--- | :--- |
| Thêm `dio` và `flutter_secure_storage` vào `mobile/pubspec.yaml` | Chưa nối `book_detail`, `listing_wizard`, `profile_storefront` (`Phase 9`) |
| `mobile/lib/core/network/{api_config.dart,token_storage.dart,api_client.dart}` | Không cài `Drift` SQLite offline |
| `RemoteSessionBootstrapRepository` (`M-APP-01`) | Không đụng 4 cụm ngoài LAB (`safe_chat`, `handover`, `safety`, `settings_notifications`) |
| `RemoteAuthRepository` (`M-AUTH-01..08`) + Presigned PUT MinIO cho Thẻ SV | Không sửa UI Screen hay Riverpod Controller |
| `RemoteDiscoveryRepository` (`M-DISC-01..04`, `M-PROF-05`) | |
| Nối switch `useMockApi` ở `splash_providers.dart`, `auth_providers.dart`, `discovery_providers.dart` | |
| Unit test `api_client_error_mapping_test.dart` | |

---

## 3. Entity & DB Delta

Không có thay đổi DB / Backend (Client-only integration phase).

---

## 4. Exact API Contracts & Client Configuration

### 4.1. Compile-time Configuration (`--dart-define`)

- `USE_MOCK_API`: mặc định `true` (`const bool.fromEnvironment('USE_MOCK_API', defaultValue: true)`).
- `API_BASE_URL`: mặc định `http://10.0.2.2:8080` cho Android Emulator (`--dart-define=API_BASE_URL=http://localhost:8080` khi chạy Windows/Web).

### 4.2. Contract Mapping (`ApiClient` → `AppApiException`)

| BE HTTP Status / `code` | Flutter `AppApiException` |
| :--- | :--- |
| `401` (`AUTH_401_EXPIRED`) *(sau khi thử refresh 1 lần thất bại)* | `SessionExpired401Exception(message)` |
| `403` (`AUTH_403_UNVERIFIED`) | `Unverified403Exception(message)` |
| `404` (`RESOURCE_404_NOT_FOUND`) | `NotFound404Exception(message, resourceId)` |
| `409` (`CONFLICT_409`) | `Conflict409Exception(message)` |
| `422` (`VALIDATION_ERROR`) | `ValidationApiException(fieldErrors: ..., message: ...)` |
| `429` (`RATE_LIMIT_LOCKED`) | `RateLimitLockedException(retryAfter: Duration(seconds: retryAfterSeconds), message: ...)` |
| `DioExceptionType.connectionTimeout / sendTimeout / receiveTimeout` (`15s`) | `Timeout15sException()` |
| `DioExceptionType.connectionError` / `SocketException` | `OfflineException()` |

### 4.3. Nhóm Endpoints được nối

- **Splash (`M-APP-01`):** `GET /api/v1/auth/me`, `PATCH /api/v1/students/me/preferences`
- **Auth (`M-AUTH-01..08`):** `GET /api/v1/universities`, `GET /api/v1/universities/{id}/courses`, `POST /api/v1/auth/otp/request`, `POST /api/v1/auth/otp/verify`, `DELETE /api/v1/auth/otp/{id}`, `POST /api/v1/auth/reauth`, `POST /api/v1/auth/refresh`, `POST /api/v1/verification/id-card/presign` → MinIO PUT (`15s`) → `POST /api/v1/verification/id-card`, `GET /api/v1/verification/id-card/status`, `DELETE /api/v1/verification/id-card/{id}`, `GET /api/v1/me/capabilities`, `PUT /api/v1/me/next-semester-courses`
- **Discovery (`M-DISC-01..04`, `M-PROF-05`):** `GET /api/v1/campuses`, `GET /api/v1/listings/feed`, `GET /api/v1/listings/search/count`, `GET /api/v1/listings/search`, `GET /api/v1/recommendations/next-semester`, `POST/DELETE /api/v1/alerts/courses/{courseCode}`, `GET/PUT /api/v1/me/next-semester-courses`, `PUT/DELETE /api/v1/favorites/{listingId}`

---

## 5. Step-by-step Mermaid Flow (Dio Interceptor & Hybrid Switch)

```mermaid
flowchart TD
    Call["Remote*Repository gọi ApiClient"] --> AddJwt["Interceptor gắn Bearer accessToken từ TokenStorage"]
    AddJwt --> Send["Dio gửi request tới API_BASE_URL"]
    Send --> Check{"HTTP Status?"}
    Check -- "2xx" --> Parse["Parse JSON -> Domain DTO"]
    Check -- "401" --> Lock["Single-Flight Refresh Lock -> POST /api/v1/auth/refresh"]
    Lock -- "Thành công" --> Save["Lưu accessToken + refreshToken mới & Replay request 1 lần"]
    Lock -- "Thất bại" --> Clear["Xóa token -> throw SessionExpired401Exception (02-12)"]
    Check -- "403 / 404 / 409 / 422 / 429" --> Map["Map ApiErrorResponse -> AppApiException tương ứng"]
    Check -- "Timeout 15s / ConnectionError" --> Net["Timeout15sException / OfflineException"]
```

---

## 6. Exact File List & Suggested Micro-commits

- `[MODIFY]` `mobile/pubspec.yaml` (thêm `dio`, `flutter_secure_storage`)
- `[MODIFY]` `mobile/lib/core/network/mock_environment.dart` (`MockEnvironmentConfig` đọc mặc định `useMockApi: ApiConfig.defaultUseMockApi`)
- `[MODIFY]` `mobile/lib/core/network/network.dart` (export `api_config.dart`, `token_storage.dart`, `api_client.dart`)
- `[NEW]` `mobile/lib/core/network/{api_config.dart,token_storage.dart,api_client.dart}`
- `[NEW]` `mobile/lib/features/splash/data/remote_session_bootstrap_repository.dart`
- `[NEW]` `mobile/lib/features/auth/data/remote_auth_repository.dart`
- `[NEW]` `mobile/lib/features/discovery/data/remote_discovery_repository.dart`
- `[MODIFY]` `mobile/lib/features/splash/presentation/splash_providers.dart`
- `[MODIFY]` `mobile/lib/features/auth/presentation/auth_providers.dart`
- `[MODIFY]` `mobile/lib/features/discovery/presentation/discovery_providers.dart`
- `[NEW]` `mobile/test/core/api_client_error_mapping_test.dart`

### Suggested Micro-commits

1. `feat(mobile-net): add dio, flutter_secure_storage, ApiConfig, TokenStorage, and ApiClient error mapper`
2. `feat(mobile-hybrid): implement RemoteSessionBootstrapRepository and RemoteAuthRepository`
3. `feat(mobile-hybrid): implement RemoteDiscoveryRepository and wire provider switches`
4. `test(mobile-net): add api_client_error_mapping_test covering 401/403/404/409/422/429 and 15s timeout`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd mobile
  flutter analyze
  flutter test
  ```
  - `flutter analyze`: `No issues found!`
  - `flutter test`: `180+` tests pass (toàn bộ test Mock cũ + `api_client_error_mapping_test.dart` kiểm tra đủ `401` single-flight refresh, `403`, `404`, `409`, `422`, `429`, `Timeout15s`, `Offline`).
- **Manual Smoke Check (Hybrid Real BE):**
  1. Bật Docker + Spring Boot `profile=lab` (`MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` nếu dùng Android Emulator).
  2. Chạy `flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080`.
  3. Đăng nhập OTP `.edu.vn` (lấy `devOtpCode` từ log BE), chọn môn kỳ tới, xem Home Feed `CS1/CS2/new_campus`, mở `SearchFilterSheet` kiểm tra `Confirm-by-preview` trả số đếm thật từ PostgreSQL.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 9`.
