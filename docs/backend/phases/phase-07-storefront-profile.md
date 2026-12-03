# Phase 7 — My Storefront 4 Tab (Soft-Delete `30d` / Restore / Permanent) + Profile & Reviews

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 6 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 7 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review (hoàn tất 100% Backend LAB!).

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#38`
- **Nhánh Git:** `feat/be-lab-p7-storefront-profile` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Cài đặt **máy trạng thái vòng đời tin đăng** (`ACTIVE` ↔ `HIDDEN` ↔ `SOLD` ↔ `TRASH` `30 ngày` → `PERMANENT DELETE` + xóa object MinIO).
  - Thực thi luật chống xóa xung đột `409 CONFLICT_409` khi `hasActiveDeal == true` (`RB-05`) và xác nhận xóa cấp 3 bắt buộc khớp `confirmCourseCode` (`Tier 3`).
  - Xây dựng `ProfileController` & `Review` entity để phục vụ Hồ sơ cá nhân (`07-01`), Hồ sơ công khai người bán (`07-06`), và Trang tất cả đánh giá kèm breakdown (`08-04`).

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 7`) | Out-of-Scope (Ngoài phạm vi LAB) |
| :--- | :--- |
| `1` JPA Entity mới (`Review`) + seed `8` reviews mẫu + `1` listing có `hasActiveDeal=true` | Không làm `POST /api/v1/reviews` (`M-PROF-03`, thuộc Handover ngoài LAB) |
| `5` endpoints Storefront trong `ListingController` (`M-LIST-04`) | Không làm Chat / Meetup / COD / Safety / Settings |
| `3` endpoints `ProfileController` (`M-PROF-01`, `M-PROF-02`, `M-PROF-04`) | |
| Dọn dẹp object trên MinIO `unibook-public` khi xóa vĩnh viễn (`DELETE .../permanent`) | |

---

## 3. Entity & DB Delta (`1` JPA Entity mới)

### `reviews` (`Review.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PK` | Review ID |
| `target_user_id` | `UUID` | `FK -> users.id`, `INDEX` | Người được đánh giá |
| `reviewer_name` | `VARCHAR(120)` | `NOT NULL` | Tên người đánh giá |
| `reviewer_initials` | `VARCHAR(8)` | `NOT NULL` | `'MA'`, `'QH'` |
| `reviewer_cohort_badge` | `VARCHAR(64)` | `NOT NULL` | `'Đã xác minh SV • K22'` |
| `rating` | `DOUBLE PRECISION` | `NOT NULL` | `4.0`..`5.0` |
| `course_code` | `VARCHAR(16)` | `NOT NULL` | `'CO2003'`... |
| `handoff_badge_label` | `VARCHAR(80)` | `NOT NULL` | `'Thư viện CS1'`, `'Đổi sách • Sảnh A1'` |
| `is_swap` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Giao dịch đổi 1–1 |
| `is_seller_role` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` | `true` = đánh giá vai trò người bán |
| `comment` | `TEXT` | `NOT NULL` | Nội dung đánh giá |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

### Seed Baseline (`DataSeeder` cập nhật)

- Seed `8` reviews cho `quochuy` và `minhanh` (đủ `5★`, `4★`, `isSellerRole=true/false`, `isSwap=true/false`).
- Đánh dấu `hasActiveDeal=true` cho `1` listing của `minhanh` để test `409 CONFLICT_409`.

---

## 4. Exact API Contracts (`8` Endpoints)

1. **`GET /api/v1/me/listings`** (`M-LIST-04`, JWT)
   - Query: `status` (optional: `ACTIVE | DRAFT | SOLD | TRASH`; bỏ trống trả tất cả).
   - Res `200 List<StorefrontListingDto>`: gồm `id`, `courseCode`, `title`, `paletteName`, `mode`, `priceVnd`, `conditionPercent`, `tab`, `highlightSummary`, `freebieSummary`, `viewsCount`, `likesCount`, `isHidden`, `hasActiveDeal`, `daysRemainingInTrash`, `statusCaption`, `completedRatingLabel`, `photos[]`, `highlightTags[]`.
2. **`PATCH /api/v1/listings/{listingId}/state`** (`M-LIST-04`, JWT Owner)
   - Req: `{"hidden": true}` hoặc `{"sold": true}` hoặc `{"sold": false}` *(mở bán lại 1 chạm `SOLD -> ACTIVE`)*.
   - Res `200 StorefrontListingDto`.
3. **`DELETE /api/v1/listings/{listingId}`** (`M-LIST-04`, JWT Owner — Soft-Delete)
   - Nếu `hasActiveDeal == true` → `409 CONFLICT_409`.
   - Ngược lại → set `status = TRASH`, `deletedAt = now`, `trashExpiresAt = now + 30 days` → Res `200 StorefrontListingDto`.
4. **`POST /api/v1/listings/{listingId}/restore`** (`M-LIST-04`, JWT Owner)
   - Nếu `status != TRASH` → `422 VALIDATION_ERROR`.
   - Khôi phục `status = ACTIVE`, `deletedAt = null`, `trashExpiresAt = null` → Res `200 StorefrontListingDto`.
5. **`DELETE /api/v1/listings/{listingId}/permanent`** (`M-LIST-04`, JWT Owner)
   - Req: `{"confirmCourseCode":"CO2003"}`.
   - Validation (`422 VALIDATION_ERROR`): nếu `status != TRASH` hoặc `confirmCourseCode` không khớp `listing.courseCode` (case-insensitive).
   - Action: Xóa toàn bộ `objectKey` (nếu non-null) trên MinIO `unibook-public` → xóa `Favorite` + `ListingImage` + `Listing` khỏi PostgreSQL → Res `204 No Content`.
6. **`GET /api/v1/me/profile`** (`M-PROF-01`, JWT)
   - Res `200 StudentProfileSummaryDto`: `userId`, `displayName`, `initials`, `universityBadge`, `isVerified`, `ratingAvg`, `reviewCount`, `semesterLabel`, `activeCount`, `soldCount`, `favoriteCount`, `featuredListingTitle`, `featuredCourseCode`, `featuredPriceLabel`, `featuredConditionPercent`.
7. **`GET /api/v1/users/{userId}/public-profile`** (`M-PROF-02`, Public)
   - Res `200 PublicSellerProfileDto`: `sellerId`, `displayName`, `initials`, `campusCohortBadge`, `isVerified`, `ratingAvg`, `reviewCount`, `completedDealsCount`, `updatedAgoLabel`, `activeListings[]`, `recentReviews[]`.
   - Error: Không tìm thấy user → `404 RESOURCE_404_NOT_FOUND`.
8. **`GET /api/v1/users/{userId}/reviews`** (`M-PROF-04`, Public)
   - Res `200 StudentReviewsDto`: `sellerId`, `ratingAvg`, `totalCount`, `fiveStarCount`, `fourStarCount`, `sellerRoleCount`, `buyerRoleCount`, `swapCount`, `items[]`.

---

## 5. Step-by-step Mermaid Flow (Listing Lifecycle State Machine)

```mermaid
stateDiagram-v2
    [*] --> ACTIVE: POST /api/v1/listings (Verified)
    ACTIVE --> ACTIVE: PATCH /state (hidden=true/false)
    ACTIVE --> SOLD: PATCH /state (sold=true)
    SOLD --> ACTIVE: PATCH /state (sold=false — Mở bán lại 1 chạm)
    ACTIVE --> TRASH: DELETE /listings/{id} (hasActiveDeal=false)
    SOLD --> TRASH: DELETE /listings/{id} (hasActiveDeal=false)
    TRASH --> ACTIVE: POST /listings/{id}/restore (trong 30 ngày)
    TRASH --> [*]: DELETE /listings/{id}/permanent (confirmCourseCode + xóa MinIO)
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/entity/Review.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/repository/ReviewRepository.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/listing/{StorefrontListingDto.java,ListingStatePatchDto.java,PermanentDeleteRequestDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/profile/{StudentProfileSummaryDto.java,PublicSellerProfileDto.java,StudentReviewItemDto.java,StudentReviewsDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/ProfileService.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/ProfileController.java`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/service/ListingManageService.java` (storefront + trash + permanent delete MinIO cleanup)
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/controller/ListingController.java` (5 storefront endpoints)
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/seed/DataSeeder.java` (seed `8` reviews + `1` listing `hasActiveDeal=true`)
- `[NEW]` `backend/http/phase7-storefront-profile.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase7StorefrontProfileTest.java`

### Suggested Micro-commits

1. `feat(storefront): add storefront tabs, state transitions, 409 active deal guard, and 30d trash lifecycle`
2. `feat(profile): add Review entity, ProfileService, ProfileController, and review breakdown APIs`
3. `test(storefront): add Phase7StorefrontProfileTest and phase7-storefront-profile.http`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass toàn bộ Phase 1..7: chuỗi `ACTIVE -> HIDDEN -> SOLD -> ACTIVE -> TRASH -> RESTORE -> TRASH -> PERMANENT`, chặn `409` khi `hasActiveDeal=true`, chặn `422` khi sai `confirmCourseCode`, thống kê Profile & breakdown Reviews khớp DB.
- **Manual Smoke Check (Postgres + MinIO thật):**
  - Chạy `backend/http/phase7-storefront-profile.http` → kiểm tra sau `DELETE .../permanent`, object ảnh biến mất khỏi MinIO Console `unibook-public`.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate — hoàn tất **100% Backend LAB**, chờ review trước khi nối Flutter ở `Phase 8`.
