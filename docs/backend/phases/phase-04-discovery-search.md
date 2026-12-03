# Phase 4 — Discovery Feed, Search/Filter `Confirm-by-preview`, Auto-Match & Course Alerts

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 2 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 4 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#35`
- **Nhánh Git:** `feat/be-lab-p4-discovery-search` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Thực hành truy vấn động đa điều kiện trong Spring Data JPA bằng `JpaSpecificationExecutor` (`ListingSpecifications`).
  - Triển khai **Confirm-by-preview** (`/search/count` và `/search` dùng chung 1 `Specification` để số đếm xem trước khớp `100%` danh sách thật).
  - Xử lý lọc theo cơ sở (`cs1`, `cs2`, `new_campus` → empty state `03-06`), gom nhóm gợi ý kỳ tới (`Next-Semester Auto-Match`), và bảng `course_alerts` với `UNIQUE(user_id, course_code)` idempotent.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 4`) | Out-of-Scope (Để các Phase sau) |
| :--- | :--- |
| `3` JPA Entities mới (`Listing`, `ListingImage`, `CourseAlert`) + enums (`ListingMode`, `ListingStatus`) | Chưa làm `GET /listings/{id}`, `alternatives`, `Favorites` (`Phase 5`) |
| `ListingSpecifications` dùng chung cho `/search/count` & `/search` | Chưa làm đăng sách `POST/PATCH /listings` (`Phase 6`) |
| Seed `9` giáo trình chuẩn + highlight pages (đủ `CO2003`, `MT2013`, `MT1005`, `CO2007`, đủ `SELL`/`SWAP`/`FREEBIE`, `cs1`/`cs2`, và `1` `SOLD`) | Chưa làm Storefront 4 tab / Trash `30d` (`Phase 7`) |
| `6` endpoints `DiscoveryController` (`M-DISC-01..04`) + cập nhật `matchedListingsCount` trong `CatalogService` | |

---

## 3. Entity & DB Delta (`3` JPA Entities mới)

### 3.1. `listings` (`Listing.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | UUIDv4 |
| `seller_id` | `UUID` | `FK -> users.id`, `NOT NULL` | Người đăng |
| `campus_id` | `VARCHAR(32)` | `FK -> campuses.id`, `NOT NULL` | `'cs1'`, `'cs2'` |
| `course_code` | `VARCHAR(16)` | `NOT NULL`, `INDEX` | `'CO2003'`, `'MT2013'`, ... |
| `title` | `VARCHAR(200)` | `NOT NULL` | Tên giáo trình |
| `cover_short_title` | `VARCHAR(64)` | `NOT NULL` | Bìa tóm tắt (`UniBookBookCover`) |
| `cover_subtitle` | `VARCHAR(80)` | `NOT NULL` | `'NXB ĐHQG 2023'` |
| `publisher_tag` | `VARCHAR(24)` | `NOT NULL` | `'CSE'`, `'BK'` |
| `palette_name` | `VARCHAR(16)` | `NOT NULL` | `'blue'`, `'mint'`, `'peach'`, `'sand'`, `'neutral'` |
| `mode` | `VARCHAR(16)` | `NOT NULL` | `SELL`, `SWAP`, `FREEBIE` |
| `price_vnd` | `INTEGER` | `NOT NULL DEFAULT 0` | Giá bán (`0` nếu FREEBIE/SWAP) |
| `original_price_vnd` | `INTEGER` | `NULL` | Giá bìa tham chiếu |
| `swap_target_course` | `VARCHAR(120)` | `NULL` | Tên/mã môn muốn đổi (`05-07`) |
| `swap_delta_vnd` | `INTEGER` | `NOT NULL DEFAULT 0` | Bù trừ `[-15000, 15000]` |
| `condition_percent` | `INTEGER` | `NOT NULL` | `50..100` |
| `condition_description` | `TEXT` | `NOT NULL` | Mô tả gáy, bìa, ghi chú |
| `highlight_label` | `VARCHAR(64)` | `NOT NULL` | `'Ít đánh dấu'`, `'Chưa viết'`, `'Highlight 14 tr'` |
| `highlight_tags_json` | `TEXT` | `NOT NULL` | JSON array chip highlight |
| `freebie_description` | `VARCHAR(255)` | `NULL` | Tặng kèm đề cương/tài liệu |
| `handoff_spots_json` | `TEXT` | `NOT NULL` | JSON array điểm giao nhận |
| `status` | `VARCHAR(16)` | `NOT NULL` | `ACTIVE`, `DRAFT`, `SOLD`, `TRASH` |
| `is_hidden` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Tạm ẩn khỏi Explore (`05-09`) |
| `has_active_deal` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Chặn xóa `409` (`Phase 7`) |
| `views_count` | `INTEGER` | `NOT NULL DEFAULT 0` | Lượt xem |
| `deleted_at` | `TIMESTAMPTZ` | `NULL` | Thời điểm vào Trash |
| `trash_expires_at` | `TIMESTAMPTZ` | `NULL` | `deleted_at + 30d` |
| `created_at` / `updated_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

### 3.2. `listing_images` (`ListingImage.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | Page/Image ID |
| `listing_id` | `UUID` | `FK -> listings.id`, `INDEX` | Tin đăng |
| `object_key` | `VARCHAR(255)` | `NULL` | MinIO key (`unibook-public`) |
| `public_url` | `VARCHAR(500)` | `NULL` | URL ảnh công khai |
| `is_cover` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Ảnh bìa |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Thứ tự hiển thị |
| `page_number_label` | `VARCHAR(32)` | `NOT NULL` | `'Tr. Bìa'`, `'Tr. 48'` |
| `chapter_label` | `VARCHAR(80)` | `NOT NULL` | `'Chương 2 • Trang 45–60'` |
| `chip_summary` | `VARCHAR(120)` | `NOT NULL` | Mô tả ngắn |
| `section_title` | `VARCHAR(160)` | `NOT NULL` | Tiêu đề mục đọc thử (`04-02`) |
| `excerpt_text` | `TEXT` | `NOT NULL` | Trích đoạn trang |
| `highlight_note_peach` | `VARCHAR(255)` | `NOT NULL` | Highlight màu đào |
| `highlight_formula_sand` | `VARCHAR(255)` | `NOT NULL` | Công thức highlight |
| `formula_aside_note` | `VARCHAR(255)` | `NOT NULL` | Ghi chú bên lề |
| `margin_handwritten_note` | `VARCHAR(255)` | `NOT NULL` | Chú thích viết tay |
| `camera_capture_summary` | `VARCHAR(255)` | `NOT NULL` | Ghi chú mực / độ sắc nét |

### 3.3. `course_alerts` (`CourseAlert.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT` | `PK IDENTITY` | Auto increment |
| `user_id` | `UUID` | `FK -> users.id` | `UNIQUE(user_id, course_code)` |
| `course_code` | `VARCHAR(16)` | `NOT NULL` | Mã môn theo dõi |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

---

## 4. Exact API Contracts (`6` Endpoints mới + `CatalogService` count)

1. **`GET /api/v1/listings/feed`** (`M-DISC-01`, Optional JWT)
   - Query: `campusId=all`, `quickChip=` (`all|freebie|swap|lowHighlight|minCondition85`), `page=0`, `size=20`.
   - Filter rule: chỉ lấy `status = ACTIVE AND isHidden = false`.
   - Res `200`:
     ```json
     {
       "items": [
         {
           "id": "uuid",
           "courseCode": "CO2003",
           "title": "Cấu trúc dữ liệu & Giải thuật (ĐHQG)",
           "coverShortTitle": "CTDL & GT",
           "coverSubtitle": "NXB ĐHQG 2023",
           "paletteName": "blue",
           "mode": "SELL",
           "priceVnd": 45000,
           "exchangeLabel": null,
           "conditionPercent": 92,
           "highlightLabel": "Ít đánh dấu",
           "freebieLabel": "Tặng đề cương",
           "sellerName": "Trần Quốc Huy",
           "sellerInitials": "QH",
           "isSellerVerified": true,
           "sellerRating": 4.9,
           "useWarmSellerAvatar": false,
           "campusId": "cs1",
           "isFavorite": false
         }
       ],
       "totalCampusBooks": 8,
       "nextSemesterMatchCount": 5,
       "isNewCampusEmpty": false,
       "hasPartialBannerError": false
     }
     ```
   - Edge case: `campusId=new_campus` → `items: []`, `totalCampusBooks: 0`, `isNewCampusEmpty: true` (`03-06`).
2. **`GET /api/v1/listings/search/count`** (`M-DISC-02`, Public)
   - Query: `q`, `mode=ALL`, `minCondition85=false`, `hasFreebie=false`, `lowHighlight=false`, `campusId=all`, `courseCode`.
   - Res `200`: `{"count": 4}`.
3. **`GET /api/v1/listings/search`** (`M-DISC-02`, Optional JWT)
   - Query giống hệt `/search/count` + `page=0`, `size=20` → dùng chung `ListingSpecifications.fromFilter(...)`.
   - Res `200`: `DiscoveryFeedResponseDto` (cấu trúc như `/feed`).
4. **`GET /api/v1/recommendations/next-semester`** (`M-DISC-03`, Optional JWT)
   - Query: `courseCodes=CO2003,MT2013`, `campusId=all`. Nếu `courseCodes` trống và có JWT → đọc từ `user_next_semester_courses`.
   - Res `200`:
     ```json
     [
       {
         "courseCode": "CO2003",
         "courseName": "Cấu trúc dữ liệu & Giải thuật",
         "listings": [ /* List<ListingSummaryDto> */ ]
       }
     ]
     ```
5. **`POST /api/v1/alerts/courses/{courseCode}`** (`M-DISC-04`, JWT)
   - Idempotent: nếu đã tồn tại `CourseAlert(userId, courseCode)` thì không báo lỗi.
   - Res `200`: `{"courseCode":"MT3011","subscribed":true}`.
6. **`DELETE /api/v1/alerts/courses/{courseCode}`** (`M-DISC-04`, JWT)
   - Idempotent: xóa nếu có.
   - Res `200`: `{"courseCode":"MT3011","subscribed":false}`.
7. *(Cập nhật từ Phase 1)* **`GET /api/v1/universities/{universityId}/courses`** → `matchedListingsCount` đếm số `Listing(ACTIVE, isHidden=false)` thật theo `courseCode`.

---

## 5. Step-by-step Mermaid Flow

```mermaid
flowchart LR
    Params["Filter Params (q, mode, minCondition85, hasFreebie, lowHighlight, campusId, courseCode)"] --> Spec["ListingSpecifications.fromFilter(...)"]
    Spec --> Count["GET /api/v1/listings/search/count -> listingRepo.count(spec)"]
    Spec --> Search["GET /api/v1/listings/search -> listingRepo.findAll(spec, pageable)"]
    UserCourses["user_next_semester_courses / query courseCodes"] --> Rec["GET /api/v1/recommendations/next-semester -> Group by courseCode"]
    Alert["POST/DELETE /api/v1/alerts/courses/{code}"] --> DB["course_alerts (UNIQUE user_id + course_code)"]
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/entity/{Listing.java,ListingImage.java,CourseAlert.java,ListingMode.java,ListingStatus.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/repository/{ListingRepository.java,ListingImageRepository.java,CourseAlertRepository.java,ListingSpecifications.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/discovery/{ListingSummaryDto.java,DiscoveryFeedResponseDto.java,SearchCountDto.java,NextSemesterCourseGroupDto.java,CourseAlertDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/DiscoveryService.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/DiscoveryController.java`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/seed/DataSeeder.java` (seed `9` listings + highlight pages)
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/service/CatalogService.java` (tính `matchedListingsCount` thật)
- `[NEW]` `backend/http/phase4-discovery.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase4DiscoverySearchTest.java`

### Suggested Micro-commits

1. `feat(listing): add Listing, ListingImage, CourseAlert entities and ListingSpecifications`
2. `feat(discovery): implement feed, confirm-by-preview search/count, auto-match, and course alerts`
3. `feat(seed): seed 9 realistic textbooks with highlight pages and real course counts`
4. `test(discovery): add Phase4DiscoverySearchTest and phase4-discovery.http`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass Phase 1..4: Feed lọc đúng `cs1`/`cs2`/`new_campus` (`isNewCampusEmpty=true`), không trả sách `SOLD` hoặc `isHidden=true`, `search/count == search.items.size()` trên mọi tổ hợp bộ lọc, `recommendations/next-semester` gom nhóm đúng, `POST/DELETE /alerts/courses/{code}` idempotent.
- **Manual Smoke Check:**
  - Chạy `backend/http/phase4-discovery.http` hoặc Swagger UI với `mode=FREEBIE`, `minCondition85=true`, và `campusId=new_campus`.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 5`.
