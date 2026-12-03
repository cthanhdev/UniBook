# Phase 3 — MinIO Private Presigned URL, Thẻ SV Dự phòng, Dev Swagger & Gate `403`

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 2 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 3 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#34`
- **Nhánh Git:** `feat/be-lab-p3-minio-id-card` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Thực hành luồng upload file riêng tư **2 bước Presigned PUT URL** vào MinIO bucket `unibook-private` bằng `MINIO_PUBLIC_ENDPOINT`.
  - Hỗ trợ sinh viên chưa có `.edu.vn` nộp ảnh mặt trước Thẻ SV (`02-06` → `02-10` → `02-11`), tự động cấp JWT trạng thái `verified=false` nếu chưa đăng nhập OTP để đồng bộ `100%` với `403` Gate (`02-13`).
  - Xử lý xóa object trên MinIO khi hủy đơn (`RB-08`), race condition khi đơn vừa được duyệt (`ALREADY_APPROVED`), và xây `DevLabController` trên Swagger để duyệt/từ chối đơn ngay trong phòng LAB.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 3`) | Out-of-Scope (Để các Phase sau) |
| :--- | :--- |
| Mở rộng `MinioStorageService` (`presignPut`, `presignGet`, `deleteObject`) | Không OCR ảnh thẻ bằng Python |
| Entity `IdCardSubmission` + enum `IdCardStatus` | Không xây Web Admin UI riêng (dùng `DevLabController` trên Swagger) |
| `5` endpoint `VerificationController` (`M-AUTH-06..08`, `M-PROF-05`) + `2` endpoint `DevLabController` | Chưa làm `Listing`, `Discovery` (`Phase 4–7`) |
| Annotation/helper kiểm tra `Verified Student` (`403 AUTH_403_UNVERIFIED`) dùng chung cho `Phase 6` | |

---

## 3. Entity & DB Delta (`1` JPA Entity mới)

### `id_card_submissions` (`IdCardSubmission.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | `submissionId` |
| `user_id` | `UUID` | `FK -> users.id`, `INDEX` | Tài khoản nộp thẻ |
| `university_id` | `VARCHAR(32)` | `FK -> universities.id` | Trường học |
| `full_name` | `VARCHAR(120)` | `NOT NULL` | Họ tên trên thẻ |
| `mssv` | `VARCHAR(32)` | `NOT NULL` | Mã số sinh viên |
| `object_key` | `VARCHAR(255)` | `NOT NULL` | Key trong `unibook-private` (`id-cards/2026-12/uuid.webp`) |
| `auto_mask_applied` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | Che vùng nhạy cảm (`SEC-01`) |
| `status` | `VARCHAR(24)` | `NOT NULL` | `PENDING_24H`, `REJECTED`, `APPROVED`, `CANCELLED` |
| `submitted_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |
| `expected_review_by` | `TIMESTAMPTZ` | `NOT NULL` | `submittedAt + 24h` |
| `rejection_reason` | `VARCHAR(255)` | `NULL` | Lý do từ chối (`02-11`) |
| `rejection_tips_json` | `TEXT` | `NULL` | JSON array 3 mẹo chụp rõ (`02-11`) |

---

## 4. Exact API Contracts (`9` HTTP routes / `7` logical specs)

1. **`POST /api/v1/verification/id-card/presign`** (`M-AUTH-06`, Optional JWT)
   - Req: `{"fileName":"card_front.webp","contentType":"image/webp"}`
   - Res `200`: `{"objectKey":"id-cards/2026-12/uuid.webp","uploadUrl":"http://localhost:9000/unibook-private/id-cards/...","expiresInSeconds":300}`
   - Error `422 VALIDATION_ERROR`: nếu `contentType` không thuộc `image/webp | image/jpeg | image/png`.
2. **`POST /api/v1/verification/id-card`** (`M-AUTH-06`, Optional JWT)
   - Req: `{"universityId":"hcmut","fullName":"Nguyễn Văn A","mssv":"2219999","maskedCardObjectKey":"id-cards/2026-12/uuid.webp","autoMaskApplied":true}`
   - Behavior: Nếu chưa có Bearer JWT → upsert `User(verified=false)` + tạo `UserSession` + cấp `accessToken` (`verified=false`) & `refreshToken`. Nếu đã login → gắn với user hiện tại.
   - Res `201`:
     ```json
     {
       "submission": {
         "submissionId": "uuid",
         "universityId": "hcmut",
         "universityName": "ĐH Bách Khoa - ĐHQG TP.HCM",
         "fullName": "Nguyễn Văn A",
         "mssv": "2219999",
         "status": "PENDING_24H",
         "submittedAt": "2026-12-03T10:00:00Z",
         "expectedReviewBy": "2026-12-04T10:00:00Z",
         "estimatedRemainingText": "~24:00",
         "maskedPreviewLabel": "Đã che vùng nhạy cảm (CCCD/Ngày sinh)",
         "rejectionReason": null,
         "rejectionTips": []
       },
       "accessToken": "eyJhbGciOi...",
       "refreshToken": "opaque-refresh"
     }
     ```
   - Error `422 VALIDATION_ERROR`: thiếu `maskedCardObjectKey`, `mssv < 5` ký tự, hoặc `universityId` sai.
3. **`GET /api/v1/verification/id-card/status`** (`M-AUTH-06`, JWT)
   - Res `200 IdCardSubmissionDto` (mới nhất) hoặc `204 No Content` nếu chưa từng nộp.
4. **`DELETE /api/v1/verification/id-card/{submissionId}`** (`M-AUTH-07`, JWT Owner)
   - Nếu đang `PENDING_24H`: xóa object trên MinIO `unibook-private`, set `status=CANCELLED`, trả `200 {"outcome":"CANCELLED","verifiedStudent":null}`.
   - Nếu vừa chuyển `APPROVED`: bảo vệ race condition, không xóa, trả `200 {"outcome":"ALREADY_APPROVED","verifiedStudent":{...}}`.
5. **`GET /api/v1/me/capabilities`** (`M-AUTH-08`, Optional JWT)
   - Res `200`:
     ```json
     {
       "isVerified": false,
       "idCardStatus": "PENDING_24H",
       "canPostListing": false,
       "canChatOrMeetup": false,
       "canBrowseAndSave": true,
       "pendingSubmission": { "submissionId": "uuid", "status": "PENDING_24H", "estimatedRemainingText": "~23:55" }
     }
     ```
6. **`GET /api/v1/me/next-semester-courses` & `PUT /api/v1/me/next-semester-courses`** (`M-AUTH-08`, `M-PROF-05`, JWT)
   - Req (`PUT`): `{"courseCodes":["CO2003","MT2013"],"autoNotifyNewMatches":true,"notifyFreebieMatches":true}`
   - Res `200`: `{"courseCodes":["CO2003","MT2013"],"autoNotifyNewMatches":true,"notifyFreebieMatches":true}`
   - Error `422`: `courseCodes` chứa mã môn rỗng/không hợp lệ.
7. **`GET /api/v1/dev/verification/id-card/pending`** (`DevLabController`, chỉ active khi `unibook.lab.dev-endpoints-enabled=true`)
   - Res `200 List<DevPendingIdCardDto>` (kèm `previewUrl` Presigned GET 5 phút để mở ảnh trực tiếp từ `unibook-private`).
8. **`POST /api/v1/dev/verification/id-card/{submissionId}/decision`** (`DevLabController`)
   - Req: `{"decision":"APPROVED","rejectionReason":null}` hoặc `{"decision":"REJECTED","rejectionReason":"Ảnh bị lóa sáng vùng MSSV"}`
   - Res `200 IdCardSubmissionDto`:
     - `APPROVED`: bật `user.verified = true`.
     - `REJECTED`: gắn sẵn 3 `rejectionTips` (`["Tránh đèn flash chiếu thẳng vào thẻ", "Chụp đủ 4 góc mặt trước trên nền phẳng", "Đảm bảo rõ MSSV và tên trường"]`).

---

## 5. Step-by-step Mermaid Flow

```mermaid
sequenceDiagram
    actor SV as Sinh viên (Chưa verified)
    participant API as VerificationController
    participant MinIO as MinIO (unibook-private)
    participant Dev as DevLabController (Swagger)

    SV->>API: POST /api/v1/verification/id-card/presign
    API->>MinIO: Ký Presigned PUT URL (5 phút)
    API-->>SV: 200 (objectKey + uploadUrl)
    SV->>MinIO: HTTP PUT file ảnh trực tiếp
    MinIO-->>SV: 200 OK
    SV->>API: POST /api/v1/verification/id-card (objectKey + MSSV)
    API-->>SV: 201 (PENDING_24H + JWT verified=false)
    SV->>API: GET /api/v1/me/capabilities
    API-->>SV: 200 (isVerified=false, canPostListing=false)
    Dev->>API: POST /api/v1/dev/verification/id-card/{id}/decision (APPROVED)
    API-->>Dev: 200 (APPROVED, user.verified=true)
    SV->>API: GET /api/v1/me/capabilities
    API-->>SV: 200 (isVerified=true, canPostListing=true)
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/entity/{IdCardSubmission.java,IdCardStatus.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/repository/IdCardSubmissionRepository.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/verification/{PresignRequestDto.java,PresignResponseDto.java,IdCardSubmitRequestDto.java,IdCardSubmissionDto.java,IdCardSubmitResponseDto.java,CancelIdCardResponseDto.java,CapabilitiesDto.java,DevPendingIdCardDto.java,DevIdCardDecisionDto.java,NextSemesterSettingsDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/VerificationService.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/{VerificationController.java,DevLabController.java}`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/service/MinioStorageService.java` (thêm `presignPut`, `presignGet`, `deleteObject`)
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/service/AuthService.java` (cập nhật `isIdCardPending24h` trong `/auth/me` + helper `requireVerifiedUser`)
- `[NEW]` `backend/http/phase3-id-card.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase3IdCardVerificationTest.java`

### Suggested Micro-commits

1. `feat(storage): add presignPut, presignGet, and deleteObject to MinioStorageService`
2. `feat(verification): add IdCardSubmission entity, capabilities, and next-semester courses APIs`
3. `feat(devlab): add DevLabController endpoints for pending ID card review and approve/reject`
4. `test(verification): add Phase3IdCardVerificationTest and phase3-id-card.http`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass Phase 1..3: Presign validation `422`, submit cấp JWT `verified=false`, cancel xóa đơn & gọi deleteObject, race `ALREADY_APPROVED`, Dev `APPROVED` mở khóa `capabilities.canPostListing=true`, Dev `REJECTED` trả đủ 3 tips, lưu/đọc `next-semester-courses`.
- **Manual Smoke Check (MinIO thật + Swagger):**
  1. Gọi `POST /api/v1/verification/id-card/presign` → dùng `curl -X PUT -T sample.webp "<uploadUrl>"` đẩy ảnh thật lên MinIO.
  2. Kiểm tra MinIO Console `http://localhost:9001` thấy object trong `unibook-private`.
  3. Gọi `GET /api/v1/dev/verification/id-card/pending` → mở `previewUrl` xem được ảnh → gọi `POST .../decision` với `APPROVED` → xác nhận `GET /api/v1/me/capabilities` trả `isVerified=true, canPostListing=true`.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 4`.
