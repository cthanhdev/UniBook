# Phase 6 — Listing Wizard 2 Bước, MinIO Public Presign (`15s`) & `403` Verified Gate

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 3 và Phase 5 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 6 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#37`
- **Nhánh Git:** `feat/be-lab-p6-listing-wizard-minio` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Thực hành upload nhiều ảnh công khai qua **MinIO Public Presigned PUT URL** vào bucket `unibook-public` (khớp timeout `15s` phía Flutter `M-LIST-02`).
  - Thực thi **Verified Student Gate (`403 AUTH_403_UNVERIFIED`)** cho tài khoản `verified=false` (bao gồm cả tài khoản vừa nộp Thẻ SV `PENDING_24H`).
  - Triển khai validation nghiệp vụ theo chế độ (`SELL`, `SWAP`, `FREEBIE`), API khung giá gợi ý theo môn (`price-guide`), và đếm tự động `autoMatchedStudentsCount` từ `user_next_semester_courses` (`Zero Cold Start`).

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 6`) | Out-of-Scope (Để các Phase sau) |
| :--- | :--- |
| `GET /api/v1/courses/{courseCode}/price-guide` (`M-LIST-01`) | Chưa làm Storefront 4 tab, Soft-Delete `30d`, Restore, Permanent Delete (`Phase 7`) |
| `POST /api/v1/media/listings/presign` (`MediaController`, `M-LIST-02`) | Chưa làm Swap Proposal Chat (`M-LIST-03`, ngoài LAB) |
| `POST /api/v1/listings` & `PATCH /api/v1/listings/{listingId}` (`M-LIST-01`) | |
| Reuse 100% các bảng `listings`, `listing_images`, `courses`, `user_next_semester_courses` | |

---

## 3. Entity & DB Delta

Không thêm bảng mới trong Phase 6. Sử dụng trực tiếp `listings`, `listing_images`, `courses`, và `user_next_semester_courses` đã tạo ở Phases 1, 2, 4.

---

## 4. Exact API Contracts (`4` Endpoints)

1. **`GET /api/v1/courses/{courseCode}/price-guide`** (`M-LIST-01`, Public)
   - Res `200`:
     ```json
     {
       "courseCode": "MT1005",
       "courseName": "Giải tích 2",
       "minVnd": 35000,
       "maxVnd": 65000,
       "suggestedVnd": 45000,
       "demandCount": 14
     }
     ```
   - Fallback: Nếu `courseCode` mới chưa có trong bảng `courses`, trả khung mặc định hợp lý (`minVnd: 30000`, `maxVnd: 70000`, `suggestedVnd: 45000`, `demandCount: 1`) — **không** trả `404` để sinh viên luôn đăng được môn mới.
2. **`POST /api/v1/media/listings/presign`** (`M-LIST-02`, JWT **Verified**)
   - Gate: `user.verified == false` → `403 AUTH_403_UNVERIFIED`.
   - Req:
     ```json
     {
       "files": [
         { "fileName": "cover.webp", "contentType": "image/webp", "isCover": true },
         { "fileName": "hl_48.webp", "contentType": "image/webp", "isCover": false }
       ]
     }
     ```
   - Res `200`:
     ```json
     [
       {
         "objectKey": "listings/2026-12/uuid-cover.webp",
         "uploadUrl": "http://localhost:9000/unibook-public/listings/2026-12/uuid-cover.webp?X-Amz-...",
         "publicUrl": "http://localhost:9000/unibook-public/listings/2026-12/uuid-cover.webp",
         "expiresInSeconds": 300
       }
     ]
     ```
   - Errors: `422 VALIDATION_ERROR` khi `files` rỗng, `files.size() > 6`, hoặc `contentType` không thuộc `image/webp | image/jpeg | image/png`.
3. **`POST /api/v1/listings`** (`M-LIST-01`, JWT **Verified**)
   - Gate: `user.verified == false` → `403 AUTH_403_UNVERIFIED`.
   - Req:
     ```json
     {
       "mode": "SELL",
       "courseCode": "MT1005",
       "title": "Giáo trình Giải tích 2 (ĐHQG)",
       "priceVnd": 45000,
       "swapTargetCourse": "",
       "swapDeltaVnd": 0,
       "conditionPercent": 92,
       "conditionNote": "Bìa phẳng, ít đánh dấu",
       "highlightTags": ["Chương 2 (Tr. 45–60)"],
       "freebieDescription": "Tặng đề cương ôn tập",
       "campusSpotIds": ["cs1"],
       "images": [
         { "objectKey": "listings/2026-12/uuid-cover.webp", "label": "Ảnh bìa", "isCover": true }
       ]
     }
     ```
   - Validation Rules (`422 VALIDATION_ERROR` với `fieldErrors` cụ thể):
     - `SELL`: `priceVnd != null && priceVnd >= 1000`
     - `SWAP`: `swapTargetCourse` không trống & `swapDeltaVnd` trong `[-15000, 15000]`
     - `FREEBIE`: ép `priceVnd = 0`
     - `conditionPercent` trong `[50, 100]`
     - `images.size() >= 1` và `<= 6`
   - Res `201 Created`:
     ```json
     {
       "listingId": "uuid",
       "autoMatchedStudentsCount": 3,
       "campusLabel": "ĐH Bách Khoa • Cơ sở 1"
     }
     ```
4. **`PATCH /api/v1/listings/{listingId}`** (`M-LIST-01`, JWT **Owner**)
   - Req: `{"title":"...","priceVnd":42000,"highlightTags":["..."],"images":[...]}` (`images.size() >= 1`).
   - Errors: Không phải chủ tin đăng → `403 AUTH_403_UNVERIFIED`; không tìm thấy → `404 RESOURCE_404_NOT_FOUND`; vi phạm rule giá/ảnh → `422 VALIDATION_ERROR`.
   - Res `200`: `BookDetailDto` (hoặc `PublishListingResponseDto`).

---

## 5. Step-by-step Mermaid Flow

```mermaid
sequenceDiagram
    actor SV as Verified Student
    participant API as Catalog / Media / ListingController
    participant MinIO as MinIO (unibook-public)
    participant DB as PostgreSQL

    SV->>API: GET /api/v1/courses/MT1005/price-guide
    API-->>SV: 200 (min 35k, max 65k, suggested 45k)
    SV->>API: POST /api/v1/media/listings/presign (2 ảnh)
    alt Chưa verified
        API-->>SV: 403 AUTH_403_UNVERIFIED
    else Đã verified
        API->>MinIO: Ký 2 Presigned PUT URLs (MINIO_PUBLIC_ENDPOINT)
        API-->>SV: 200 (uploadUrl + publicUrl)
        SV->>MinIO: PUT 2 ảnh song song
        SV->>API: POST /api/v1/listings (kèm objectKeys)
        API->>DB: Insert Listing(ACTIVE) + ListingImages + count user_next_semester_courses
        API-->>SV: 201 (listingId + autoMatchedStudentsCount)
    end
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/media/{ListingPresignRequestDto.java,ListingPresignItemDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/listing/{CoursePriceGuideDto.java,CreateListingRequestDto.java,UpdateListingRequestDto.java,ListingImageInputDto.java,PublishListingResponseDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/ListingManageService.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/MediaController.java`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/controller/{CatalogController.java,ListingController.java}` (thêm `price-guide`, `POST /listings`, `PATCH /listings/{id}`)
- `[NEW]` `backend/http/phase6-listing-minio.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase6ListingWizardMinioTest.java`

### Suggested Micro-commits

1. `feat(media): add MediaController and public MinIO presign endpoint with 403 verified gate`
2. `feat(listing): add price-guide, POST /listings, and PATCH /listings/{id} with SELL/SWAP/FREEBIE rules`
3. `test(listing): add Phase6ListingWizardMinioTest and phase6-listing-minio.http`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass Phase 1..6: Tài khoản `baongoc` (`verified=false`) nhận `403 AUTH_403_UNVERIFIED` ở cả `presign` và `POST /listings`; rule `422` cho `SELL`/`SWAP`/`FREEBIE`/thiếu ảnh; đăng thành công xuất hiện ngay trên `GET /listings/feed` và tính đúng `autoMatchedStudentsCount`; user khác gọi `PATCH` nhận `403`.
- **Manual Smoke Check (MinIO thật):**
  1. Gọi `POST /api/v1/media/listings/presign` với JWT của `minhanh`.
  2. Dùng `curl -X PUT -T sample.webp "<uploadUrl>"` tải ảnh lên `unibook-public` → mở `publicUrl` trên trình duyệt xác nhận ảnh tải trực tiếp được.
  3. Gọi `POST /api/v1/listings` qua Swagger → gọi `GET /api/v1/listings/{id}` xác nhận dữ liệu khớp.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 7`.
