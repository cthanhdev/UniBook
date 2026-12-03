# Phase 5 — Book Detail Minh bạch, Highlight Pages, `404` Alternatives & Favorites

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 4 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 5 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ review.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#36`
- **Nhánh Git:** `feat/be-lab-p5-book-detail-fav` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Xây dựng API chi tiết giáo trình minh bạch (`GET /api/v1/listings/{listingId}`) trả đủ độ mới `%`, ảnh/trang highlight (`HighlightPageDetail`), freebie đi kèm, thông tin người bán (`BookSellerSummary`) và tăng `viewsCount`.
  - Xử lý chính xác sách đã bán (`SOLD` → `04-05`), sách đã xóa/không tồn tại (`404 RESOURCE_404_NOT_FOUND` kèm `resourceId` → `04-07`), và API gợi ý sách thay thế cùng môn (`alternatives`).
  - Xây dựng bảng trung gian `favorites` với `UNIQUE(user_id, listing_id)` để `PUT`/`DELETE` hoạt động idempotent dưới thao tác bấm đúp `<100ms` và đồng bộ `isFavorite` trên `DiscoveryService`.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 5`) | Out-of-Scope (Để các Phase sau) |
| :--- | :--- |
| `1` JPA Entity mới (`Favorite`) + `FavoriteRepository` | Chưa làm `POST /media/listings/presign`, `POST/PATCH /listings` (`Phase 6`) |
| `BookDetailService`, `FavoriteService`, `ListingController` (Read endpoints), `FavoriteController` | Chưa làm Storefront 4 tab / Trash `30d` / Profile & Reviews (`Phase 7`) |
| Cập nhật `DiscoveryService` để trả `isFavorite` thật theo user đang đăng nhập | |
| Seed `2` favorites mẫu cho `minhanh` | |

---

## 3. Entity & DB Delta (`1` JPA Entity mới)

### `favorites` (`Favorite.java`)

| Cột | Kiểu SQL | Ràng buộc | Ghi chú |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT` | `PK IDENTITY` | Auto increment |
| `user_id` | `UUID` | `FK -> users.id`, `NOT NULL` | `UNIQUE(user_id, listing_id)` |
| `listing_id` | `UUID` | `FK -> listings.id`, `NOT NULL` | Sách được thả tim |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL` | UTC |

---

## 4. Exact API Contracts (`5` Endpoints)

1. **`GET /api/v1/listings/{listingId}`** (`M-BOOK-01`, Optional JWT)
   - Behavior:
     - Nếu không tồn tại, hoặc `status == TRASH`, hoặc `status == DRAFT` (mà caller không phải owner) → throw `404 RESOURCE_404_NOT_FOUND` với `resourceId = listingId`.
     - Nếu `status == ACTIVE` hoặc `SOLD`: tăng `viewsCount += 1`, map `status` thành `AVAILABLE` (nếu `ACTIVE`) hoặc `SOLD`.
   - Res `200`:
     ```json
     {
       "id": "uuid",
       "courseCode": "CO2003",
       "title": "Cấu trúc dữ liệu & Giải thuật",
       "coverShortTitle": "CTDL & GT",
       "coverSubtitle": "NXB ĐHQG 2023",
       "publisherTag": "CSE",
       "paletteName": "blue",
       "postedAgoLabel": "Đăng 2 giờ trước",
       "mode": "SELL",
       "priceVnd": 45000,
       "originalPriceVnd": 98000,
       "exchangeTargetLabel": null,
       "conditionPercent": 92,
       "conditionDescription": "Bìa cứng phẳng, không rách gáy...",
       "highlightPages": [
         {
           "id": "uuid",
           "pageNumberLabel": "Tr. 48",
           "chapterLabel": "Chương 2 • Trang 45–60",
           "chipSummary": "Tr. 45–60: Highlight thuật toán",
           "sectionTitle": "Cây nhị phân tìm kiếm (BST)",
           "excerptText": "...",
           "highlightNotePeach": "Độ phức tạp trung bình O(log n)",
           "highlightFormulaSand": "T(n) = T(n/2) + O(1)",
           "formulaAsideNote": "Hay ra thi giữa kỳ",
           "marginHandwrittenNote": "Lưu ý cây lệch",
           "cameraCaptureSummary": "Bút highlight nhẹ, không lem mặt sau",
           "footerCredit": "© Khoa KH&KT Máy Tính • ĐHQG TP.HCM",
           "isCover": false
         }
       ],
       "freebieDescription": "Tặng bộ đề thi HK241",
       "seller": {
         "sellerId": "uuid",
         "displayName": "Trần Quốc Huy",
         "initials": "QH",
         "campusCohortBadge": "ĐH Bách Khoa K21",
         "isVerified": true,
         "rating": 4.9,
         "ratingCount": 18,
         "responseRateLabel": "Phản hồi ~8 phút",
         "handoffSpots": ["Thư viện CS1", "Sảnh H1 - Dĩ An"],
         "useWarmAvatar": false
       },
       "status": "AVAILABLE",
       "isFavorite": true,
       "favoriteCount": 5
     }
     ```
2. **`GET /api/v1/listings/alternatives`** (`M-BOOK-02`, Public)
   - Query: `courseCode=CO2003`, `excludeListingId=uuid`, `limit=4`.
   - Res `200`: `List<BookAlternativeDto>` (tối đa `limit` sách `status=ACTIVE && isHidden=false` cùng `courseCode`, loại trừ `excludeListingId`).
3. **`PUT /api/v1/favorites/{listingId}`** (`M-BOOK-03`, JWT)
   - Idempotent: kiểm tra tồn tại `Favorite(userId, listingId)` trước khi insert.
   - Res `200`: `{"listingId":"uuid","isFavorite":true,"favoriteCount":5}`.
   - Errors: `401 AUTH_401_EXPIRED` nếu thiếu JWT; `404 RESOURCE_404_NOT_FOUND` nếu `listingId` không tồn tại.
4. **`DELETE /api/v1/favorites/{listingId}`** (`M-BOOK-03`, JWT)
   - Idempotent: xóa nếu có.
   - Res `200`: `{"listingId":"uuid","isFavorite":false,"favoriteCount":4}`.
5. **`GET /api/v1/me/favorites`** (`M-BOOK-04`, JWT)
   - Res `200`: `List<FavoriteListingDto>` (`id`, `courseCode`, `title`, `coverShortTitle`, `coverSubtitle`, `paletteName`, `mode`, `priceVnd`, `exchangeLabel`, `conditionPercent`, `highlightTag`, `freebieTag`, `sellerName`, `sellerInitials`, `sellerRating`, `status`: `AVAILABLE | SOLD | REMOVED_404`, `savedAtLabel`).

---

## 5. Step-by-step Mermaid Flow

```mermaid
sequenceDiagram
    actor SV as Sinh viên
    participant API as ListingController / FavoriteController
    participant DB as PostgreSQL

    SV->>API: GET /api/v1/listings/{listingId}
    alt Sách ACTIVE hoặc SOLD
        API->>DB: Load Listing + ListingImages + Seller + count(favorites), +1 viewsCount
        API-->>SV: 200 BookDetailDto (status=AVAILABLE hoặc SOLD)
    else Sách TRASH / không tồn tại
        API-->>SV: 404 RESOURCE_404_NOT_FOUND (resourceId)
        SV->>API: GET /api/v1/listings/alternatives?courseCode=CO2003&excludeListingId=...
        API-->>SV: 200 List<BookAlternativeDto> (<= 4 sách ACTIVE)
    end
    SV->>API: PUT /api/v1/favorites/{listingId} (bấm đúp 2 lần)
    API->>DB: Idempotent insert (UNIQUE user_id + listing_id)
    API-->>SV: 200 (favoriteCount không tăng đúp)
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `backend/src/main/java/com/unibook/lab/entity/Favorite.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/repository/FavoriteRepository.java`
- `[NEW]` `backend/src/main/java/com/unibook/lab/dto/book/{HighlightPageDto.java,BookSellerSummaryDto.java,BookDetailDto.java,BookAlternativeDto.java,FavoriteToggleResponseDto.java,FavoriteListingDto.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/service/{BookDetailService.java,FavoriteService.java}`
- `[NEW]` `backend/src/main/java/com/unibook/lab/controller/{ListingController.java,FavoriteController.java}`
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/service/DiscoveryService.java` (gắn `isFavorite` thật)
- `[MODIFY]` `backend/src/main/java/com/unibook/lab/seed/DataSeeder.java` (seed `2` favorites mẫu)
- `[NEW]` `backend/http/phase5-book-fav.http`
- `[NEW]` `backend/src/test/java/com/unibook/lab/Phase5BookDetailFavoriteTest.java`

### Suggested Micro-commits

1. `feat(book): add Favorite entity, repository, and book detail DTOs`
2. `feat(book): implement BookDetailService, FavoriteService, and Listing/Favorite read endpoints`
3. `feat(discovery): hydrate real isFavorite flag in DiscoveryService`
4. `test(book): add Phase5BookDetailFavoriteTest and phase5-book-fav.http`

---

## 7. Automated & Manual Verification Gate

- **Automated Test:**
  ```powershell
  cd backend
  .\mvnw.cmd test
  ```
  - Pass Phase 1..5: `GET /listings/{id}` trả đủ highlight pages & tăng `viewsCount`; sách `SOLD` trả `status=SOLD`; ID không tồn tại/`TRASH` trả `404 RESOURCE_404_NOT_FOUND` có `resourceId`; `alternatives` loại trừ `excludeListingId`; `PUT/DELETE /favorites` idempotent & phản ánh đúng trong `/me/favorites` và `DiscoveryFeed`.
- **Manual Smoke Check:**
  - Test trên Swagger UI hoặc `phase5-book-fav.http` với 1 sách `ACTIVE`, 1 sách `SOLD` seed sẵn và 1 UUID không tồn tại.
- **Hard Stop:** Dừng hoàn toàn sau khi pass Gate, chờ review/duyệt trước khi sang `Phase 6`.
