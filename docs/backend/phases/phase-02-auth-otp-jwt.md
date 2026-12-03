# Phase 2 — Auth `.edu.vn` OTP 6 Số, Lockout `429` & JWT Access/Refresh/Sessions

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 1 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 2 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#33`
- **Nhánh Git:** `feat/be-lab-p2-auth-otp-jwt` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Cài đặt **Spring Security Stateless JWT (`JJWT`)** với `JwtAuthenticationFilter`, `Access Token (30m)` và `Refresh Token (7d)` lưu băm (`SHA-256`) trong bảng `user_sessions` của PostgreSQL.
  - Xây dựng luồng OTP 6 số cho email `.edu.vn` (`OtpChallenge` lưu PostgreSQL, TTL `5 phút`, cooldown gửi lại `119s`, in log server + trả kèm `devOtpCode` ở profile `lab`).
  - Thực thi cơ chế chống brute-force lockout `15:00` (`429 RATE_LIMIT_LOCKED`), hủy hiệu lực OTP cũ (`RB-08`), tái xác thực `401` tại chỗ (`02-12`), bootstrap session (`/auth/me`) và quản lý/thu hồi phiên đa thiết bị.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 2`) | Out-of-Scope (Để các Phase sau) |
| :--- | :--- |
| `SecurityConfig` (Stateless JWT + `AuthenticationEntryPoint` trả `401 AUTH_401_EXPIRED` JSON chuẩn) | Chưa làm nộp Thẻ SV MinIO & Dev Swagger (`Phase 3`) |
| `JwtProperties`, `JwtService`, `AuthenticatedUser`, `JwtAuthenticationFilter` | Chưa làm `Listing`, `Discovery`, `Favorites` (`Phase 4–7`) |
| `4` JPA Entities mới (`User`, `UserSession`, `OtpChallenge`, `UserNextSemesterCourse`) | Không dùng SMTP thật hay Redis |
| `11` REST endpoints của `AuthController` (`M-APP-01`, `M-AUTH-02..05`, `M-SETT-04`) | |
| Seed `3` tài khoản sinh viên mẫu (`minhanh`, `quochuy`, `baongoc`) | |

---

## 3. Entity & DB Delta (`4` JPA Entities mới)

### 3.1. `users` (`User.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | UUIDv4 |
| `university_id` | `VARCHAR(32)` | `FK -> universities.id`, `NOT NULL` | `'hcmut'` |
| `preferred_campus_id` | `VARCHAR(32)` | `FK -> campuses.id`, `NULL` | `'cs1'`, `'cs2'` |
| `email` | `VARCHAR(160)` | `UNIQUE NOT NULL` | `'minhanh@hcmut.edu.vn'` |
| `mssv` | `VARCHAR(32)` | `NOT NULL` | `UNIQUE(university_id, mssv)` |
| `full_name` | `VARCHAR(120)` | `NOT NULL` | `'Nguyễn Minh Anh'`... |
| `cohort` | `VARCHAR(16)` | `NOT NULL` | `'K22'`, `'K21'`, `'K23'` |
| `verified` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | `true` sau OTP hoặc duyệt thẻ |
| `has_completed_onboarding` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Flag `01-03..05` |
| `notification_permission_granted` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Flag OS permission |
| `auto_notify_new_matches` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Flag `07-07` |
| `notify_freebie_matches` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Flag `07-07` |
| `rating_avg` | `DOUBLE PRECISION` | `NOT NULL DEFAULT 5.0` | Cache điểm đánh giá |
| `review_count` | `INTEGER` | `NOT NULL DEFAULT 0` | Tổng đánh giá |
| `completed_deals_count` | `INTEGER` | `NOT NULL DEFAULT 0` | Tổng giao dịch |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

### 3.2. `user_sessions` (`UserSession.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | Session ID |
| `user_id` | `UUID` | `FK -> users.id`, `INDEX` | Chủ phiên |
| `refresh_token_hash` | `VARCHAR(128)` | `UNIQUE NOT NULL` | SHA-256 của opaque refresh token |
| `device_name` | `VARCHAR(120)` | `NOT NULL` | `'Android Emulator'` |
| `last_active_at` | `TIMESTAMPTZ` | `NOT NULL` | Cập nhật khi refresh |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | `now + 7 days` |
| `revoked_at` | `TIMESTAMPTZ` | `NULL` | Non-null = phiên bị thu hồi |

### 3.3. `otp_challenges` (`OtpChallenge.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | `otpSessionId` |
| `mode` | `VARCHAR(16)` | `NOT NULL` | `REGISTER`, `SIGN_IN`, `REAUTH` |
| `university_id` | `VARCHAR(32)` | `NOT NULL` | Trường chọn |
| `email` | `VARCHAR(160)` | `NOT NULL`, `INDEX` | Email nhận OTP |
| `mssv` | `VARCHAR(32)` | `NOT NULL` | MSSV >= 5 ký tự |
| `otp_code` | `VARCHAR(6)` | `NOT NULL` | 6 chữ số ngẫu nhiên |
| `failed_attempts` | `INTEGER` | `NOT NULL DEFAULT 0` | Đếm sai; `>= 5` → lock `900s` |
| `expires_at` | `TIMESTAMPTZ` | `NOT NULL` | `now + 300s` (`5m`) |
| `locked_until` | `TIMESTAMPTZ` | `NULL` | `now + 900s` (`15m`) |
| `invalidated` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Hủy khi đổi email/resend (`RB-08`) |
| `used_at` | `TIMESTAMPTZ` | `NULL` | Thời điểm verify thành công |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

### 3.4. `user_next_semester_courses` (`UserNextSemesterCourse.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT` | `PK IDENTITY` | Auto increment |
| `user_id` | `UUID` | `FK -> users.id` | `UNIQUE(user_id, course_code)` |
| `course_code` | `VARCHAR(16)` | `FK -> courses.code` | `'CO2003'`, `'MT2013'`, `'MT1005'` |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

### Seed Baseline (`DataSeeder` cập nhật)

- `minhanh@hcmut.edu.vn` (`2210482`, `K22`, `verified=true`, `cs1`, gắn sẵn `CO2003`, `MT2013`, `MT1005`)
- `quochuy@hcmut.edu.vn` (`2110889`, `K21`, `verified=true`, `cs1`)
- `baongoc@hcmut.edu.vn` (`2310114`, `K23`, `verified=false`, `cs2` — phục vụ test Gate `403`)

---

## 4. Exact API Contracts (`11` Endpoints)

1. **`POST /api/v1/auth/otp/request`** (`M-AUTH-02`, Public)
   - Req: `{"mode":"REGISTER","universityId":"hcmut","email":"2210482@hcmut.edu.vn","mssv":"2210482"}`
   - Res `200`: `{"otpSessionId":"uuid","email":"2210482@hcmut.edu.vn","expiresInSeconds":300,"resendCooldownSeconds":119,"attemptsRemaining":5,"devOtpCode":"482910"}`
   - Errors: `422 VALIDATION_ERROR` (email không kết thúc bằng `@<allowedEmailDomain>`, MSSV `< 5` ký tự); `429 RATE_LIMIT_LOCKED` (`retryAfterSeconds`).
2. **`POST /api/v1/auth/otp/verify`** (`M-AUTH-03`, Public)
   - Req: `{"otpSessionId":"uuid","otpCode":"482910","deviceName":"Android Emulator"}`
   - Res `200`:
     ```json
     {
       "accessToken": "eyJhbGciOi...",
       "refreshToken": "opaque-refresh-token",
       "student": {
         "studentId": "uuid",
         "fullName": "Nguyễn Minh Anh",
         "cohort": "K22",
         "universityId": "hcmut",
         "universityName": "ĐH Bách Khoa - ĐHQG TP.HCM",
         "email": "2210482@hcmut.edu.vn",
         "mssv": "2210482",
         "isVerified": true
       }
     }
     ```
   - Errors: `422 VALIDATION_ERROR` (`fieldErrors.otpCode` khi mã sai, hết hạn `5m`, hoặc `invalidated=true`); sai lần thứ 5 → `429 RATE_LIMIT_LOCKED` (`retryAfterSeconds: 900`).
3. **`DELETE /api/v1/auth/otp/{otpSessionId}`** (`M-AUTH-05`, Public) → `200 {"invalidated": true}`.
4. **`POST /api/v1/auth/reauth`** (`M-AUTH-04`, Public) → Req `{"otpSessionId":"uuid","otpCode":"482910","deviceName":"Android Emulator"}` → Res `200` `{accessToken, refreshToken, student}`.
5. **`GET /api/v1/auth/otp/lockout-status?email=...`** (`M-AUTH-04`, Public) → Res `200 {"locked": false, "retryAfterSeconds": 0, "attemptsRemaining": 5}`.
6. **`POST /api/v1/auth/refresh`** (`M-AUTH-03`, Public) → Req `{"refreshToken":"..."}` → Res `200` `{accessToken, refreshToken, student}`; nếu token thu hồi/hết hạn/không tồn tại → `401 AUTH_401_EXPIRED`.
7. **`GET /api/v1/auth/me`** (`M-APP-01`, Optional JWT)
   - Không có `Authorization`: `200 {"startupState":"FIRST_LAUNCH","hasCompletedOnboarding":false,"isVerifiedStudent":false,"isIdCardPending24h":false,"notificationPermissionGranted":false,"campusName":null}`
   - Có JWT hợp lệ: `200 {"startupState":"AUTHENTICATED","hasCompletedOnboarding":true,"isVerifiedStudent":true,"isIdCardPending24h":false,"notificationPermissionGranted":true,"campusName":"Cơ sở 1 — Lý Thường Kiệt"}`
   - JWT hỏng/hết hạn: `401 AUTH_401_EXPIRED`.
8. **`PATCH /api/v1/students/me/preferences`** (`M-APP-01`, JWT) → Req `{"hasCompletedOnboarding":true,"notificationPermissionGranted":true,"preferredCampusId":"cs1"}` → Res `200` `SessionBootstrapDto`.
9. **`GET /api/v1/auth/sessions`** (`M-SETT-04`, JWT) → Res `200 List<DeviceSessionDto>` (`sessionId`, `deviceName`, `lastActiveAt`, `isCurrent`).
10. **`DELETE /api/v1/auth/sessions/{sessionId}`** (`M-SETT-04`, JWT) → Res `200 {"revoked": true}` (404 nếu không thuộc user).
11. **`DELETE /api/v1/auth/sessions/others`** (`M-SETT-04`, JWT) → Res `200 {"revokedCount": 2}` (set `revokedAt = now` cho các session khác `currentSessionId` trong JWT claim `sid`).

---

## 5. Step-by-step Mermaid Flow

```mermaid
sequenceDiagram
    actor SV as Client
    participant Filter as JwtAuthenticationFilter
    participant Auth as AuthController / AuthService
    participant DB as PostgreSQL

    SV->>Auth: POST /api/v1/auth/otp/request
    Auth->>DB: Check lockout -> invalidate OTP cũ -> insert OtpChallenge
    Auth-->>SV: 200 (devOtpCode trong lab)
    SV->>Auth: POST /api/v1/auth/otp/verify (sai 5 lần)
    Auth->>DB: failedAttempts = 5 -> lockedUntil = now + 15m
    Auth-->>SV: 429 RATE_LIMIT_LOCKED (retryAfterSeconds=900)
    SV->>Auth: POST /api/v1/auth/otp/verify (mã đúng)
    Auth->>DB: Upsert User(verified=true) + Insert UserSession
    Auth-->>SV: 200 (accessToken + refreshToken + student)
    SV->>Filter: GET /api/v1/auth/sessions (Bearer accessToken)
    Filter->>Auth: Set SecurityContext(AuthenticatedUser)
    Auth-->>SV: 200 List<DeviceSessionDto>
    SV->>Auth: DELETE /api/v1/auth/sessions/others
    Auth->>DB: Revoke mọi session khác
    Auth-->>SV: 200 OK
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/security/{JwtProperties.java,JwtService.java,AuthenticatedUser.java,JwtAuthenticationFilter.java,SecurityConfig.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/entity/{User.java,UserSession.java,OtpChallenge.java,UserNextSemesterCourse.java,OtpMode.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/repository/{UserRepository.java,UserSessionRepository.java,OtpChallengeRepository.java,UserNextSemesterCourseRepository.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/auth/{OtpRequestDto.java,OtpChallengeResponseDto.java,OtpVerifyRequestDto.java,AuthTokenResponseDto.java,AuthStudentDto.java,RefreshTokenRequestDto.java,LockoutStatusDto.java,SessionBootstrapDto.java,PreferencesPatchDto.java,DeviceSessionDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/AuthService.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/AuthController.java`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/seed/DataSeeder.java` (seed `3` SV mẫu)
- `[MODIFY]` `backend/src/main/resources/{application.yml,application-lab.yml}` (JWT secret/TTL & `unibook.lab.expose-dev-otp`)
- `[NEW]` `backend/http/phase2-auth.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase2AuthOtpJwtTest.java`

### Suggested Micro-commits

1. `feat(auth): add User, UserSession, OtpChallenge, UserNextSemesterCourse entities and repositories`
2. `feat(security): configure stateless JWT filter, SecurityConfig, and 401 envelope entry point`
3. `feat(auth): implement OTP request/verify, 429 lockout, refresh, /auth/me, and session revocation`
4. `test(auth): add Phase2AuthOtpJwtTest and phase2-auth.http smoke script`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass toàn bộ `Phase1CatalogAndErrorTest` + `Phase2AuthOtpJwtTest`:
    - Sai domain email / MSSV `< 5` → `422 VALIDATION_ERROR` với `fieldErrors`.
    - Request OTP + verify đúng → `200` + JWT gọi `GET /api/v1/auth/me` trả `AUTHENTICATED`.
    - Sai OTP 5 lần → `429 RATE_LIMIT_LOCKED` (`retryAfterSeconds > 0`), `/lockout-status` báo `locked=true`.
    - `DELETE /api/v1/auth/otp/{id}` làm mã cũ verify thất bại (`422`).
    - `POST /api/v1/auth/refresh` cấp token mới; `DELETE /api/v1/auth/sessions/others` làm refresh token cũ bị `401 AUTH_401_EXPIRED`.
- **Manual Smoke Check:**
  - Chạy `backend/http/phase2-auth.http` hoặc Swagger UI: lấy `devOtpCode` từ response/log → verify → bấm `Authorize` dán Bearer JWT → gọi `/auth/me` & `/auth/sessions`.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 3`.
