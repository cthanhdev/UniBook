# Phase 9 — Tích hợp Flutter Hybrid Chặng 2 (`BookDetail`, `ListingWizard + MinIO`, `ProfileStorefront`) & Nghiệm thu E2E

> **Master Spec:** [`docs/backend/LAB-BACKEND-SPEC.md`](../LAB-BACKEND-SPEC.md)  
> **Phụ thuộc:** Phase 7 (100% BE LAB) và Phase 8 đã merge vào `develop`.  
> **Quy tắc cứng:** Chỉ làm đúng Phase 9 trên nhánh riêng tách từ `develop`. Pass Gate rồi **dừng hoàn toàn** chờ nghiệm thu cuối.

---

## 1. Git Branch, Issue & Mục tiêu LAB

- **GitHub Issue:** `#40`
- **Nhánh Git:** `feat/be-lab-p9-flutter-hybrid-c2` *(tách từ `develop`)*
- **Mục tiêu LAB:**
  - Hoàn tất nối `3` cụm lõi còn lại của Flutter (`book_detail`, `listing_wizard`, `profile_storefront`) vào Backend Spring Boot + MinIO thật qua `ApiClient` (`Dio`).
  - Thực hiện upload ảnh sách lên MinIO `unibook-public` có progress `%` (`UploadProgressSnapshot`), hỗ trợ `CancelToken` (`RB-08`) và timeout cứng `15s` (`Timeout15sException`).
  - Bảo đảm `4` cụm ngoài phạm vi LAB (`safe_chat`, `handover`, `safety`, `settings_notifications`) giữ nguyên Mock chạy mượt không crash khi điều hướng toàn app, đồng thời cập nhật trạng thái `[BE Integrated]` trong `FE-MOCK-TO-BE-CONTRACT.md` và `memory/progress.md`.

---

## 2. Phạm vi (`In-Scope` vs `Out-of-Scope`)

| In-Scope (`Phase 9`) | Out-of-Scope (Giữ Mock an toàn) |
| :--- | :--- |
| `RemoteBookDetailRepository` (`M-BOOK-01..04`) | `MockSafeChatRepository` (`M-CHAT-*`, `M-LIST-03`) |
| `RemoteListingWizardRepository` (`M-LIST-01`, `M-LIST-02`, `M-LIST-04` drafts/reopen) | `MockHandoverRepository` (`M-HAND-*`, `M-PROF-03`) |
| `RemoteProfileStorefrontRepository` (`M-LIST-04`, `M-PROF-01`, `M-PROF-02`, `M-PROF-04`) | `MockSafetyRepository` (`M-SAFE-*`) |
| Nối switch `useMockApi == false` tại `book_detail_providers.dart`, `listing_wizard_providers.dart`, `profile_storefront_providers.dart` | `MockSettingsNotificationsRepository` (`M-SETT-*`) |
| Test DTO parsing `remote_repositories_dto_parsing_test.dart` | Không sửa UI Screen hay Controller |
| Cập nhật `[BE Integrated]` trong `docs/api/FE-MOCK-TO-BE-CONTRACT.md` & `memory/progress.md` | |

---

## 3. Entity & DB Delta

Không có thay đổi DB / Backend (Client-only integration + E2E acceptance phase).

---

## 4. Exact API Contracts được nối

- **Book Detail & Favorites (`M-BOOK-01..04`):**
  - `GET /api/v1/listings/{listingId}` → map sang `BookDetailData` (bắt `404` → `NotFound404Exception` mở `04-07`).
  - `GET /api/v1/listings/alternatives` → map sang `List<BookAlternativeItem>`.
  - `PUT /api/v1/favorites/{listingId}` & `DELETE /api/v1/favorites/{listingId}` → trả `favoriteCount` thật.
  - `GET /api/v1/me/favorites` → map sang `List<FavoriteListingItem>`.
- **Listing Wizard & MinIO Public Upload (`M-LIST-01`, `M-LIST-02`):**
  - `GET /api/v1/courses/{courseCode}/price-guide` → `CoursePriceGuide`.
  - `POST /api/v1/media/listings/presign` → upload song song các ảnh qua `ApiClient.putToPresignedUrl(..., cancelToken: ..., sendTimeout: Duration(seconds: 15), onSendProgress: ...)` phát `Stream<UploadProgressSnapshot>` → gán `uploadedObjectKey` vào `PickedListingPhoto`.
  - `POST /api/v1/listings` → `PublishListingResult` (bắt `403` → `Unverified403Exception` mở `02-13`; bắt `422` → `ValidationApiException` cuộn tới field lỗi `05-04`).
- **Storefront 4 Tab, Trash `30d` & Profile/Reviews (`M-LIST-04`, `M-PROF-01`, `M-PROF-02`, `M-PROF-04`):**
  - `GET /api/v1/me/listings` + hợp nhất local drafts → `List<StorefrontListingItem>`.
  - `PATCH /api/v1/listings/{id}` (edit tin đăng), `PATCH /api/v1/listings/{id}/state` (`hidden` / `sold` / reopen).
  - `DELETE /api/v1/listings/{id}` (bắt `409` → `Conflict409Exception` nếu `hasActiveDeal=true`).
  - `POST /api/v1/listings/{id}/restore`, `DELETE /api/v1/listings/{id}/permanent`.
  - `GET /api/v1/me/profile`, `GET /api/v1/users/{userId}/public-profile`, `GET /api/v1/users/{userId}/reviews`.

---

## 5. Step-by-step Mermaid Flow (Complete E2E Hybrid Flow)

```mermaid
sequenceDiagram
    actor User as Sinh viên trên Flutter
    participant App as mobile/ (USE_MOCK_API=false)
    participant BE as Spring Boot (:8080)
    participant MinIO as MinIO (:9000)

    User->>App: Đăng sách mới (2 bước + 2 ảnh)
    App->>BE: POST /api/v1/media/listings/presign
    BE-->>App: 200 (2 uploadUrl + publicUrl)
    App->>MinIO: PUT 2 ảnh (progress %, CancelToken, timeout 15s)
    App->>BE: POST /api/v1/listings
    BE-->>App: 201 (listingId + autoMatchedStudentsCount)
    User->>App: Mở Gian hàng -> Tạm ẩn / Xóa mềm -> Thùng rác -> Khôi phục
    App->>BE: PATCH /state, DELETE, POST /restore
    User->>App: Bấm Tab Chat / Trung tâm An toàn
    App->>App: Chạy mượt qua MockSafeChatRepository / MockSafetyRepository (không crash)
```

---

## 6. Exact File List & Suggested Micro-commits

- `[NEW]` `mobile/lib/features/book_detail/data/remote_book_detail_repository.dart`
- `[NEW]` `mobile/lib/features/listing_wizard/data/remote_listing_wizard_repository.dart`
- `[NEW]` `mobile/lib/features/profile_storefront/data/remote_profile_storefront_repository.dart`
- `[MODIFY]` `mobile/lib/features/book_detail/presentation/book_detail_providers.dart`
- `[MODIFY]` `mobile/lib/features/listing_wizard/presentation/listing_wizard_providers.dart`
- `[MODIFY]` `mobile/lib/features/profile_storefront/presentation/profile_storefront_providers.dart`
- `[NEW]` `mobile/test/core/remote_repositories_dto_parsing_test.dart`
- `[MODIFY]` `docs/api/FE-MOCK-TO-BE-CONTRACT.md` (cập nhật `[BE Integrated]` cho các Mock ID thuộc LAB)
- `[MODIFY]` `memory/progress.md`

### Suggested Micro-commits

1. `feat(mobile-hybrid): implement RemoteBookDetailRepository and wire book_detail_providers`
2. `feat(mobile-hybrid): implement RemoteListingWizardRepository with MinIO presigned PUT progress and 15s timeout`
3. `feat(mobile-hybrid): implement RemoteProfileStorefrontRepository and wire storefront/profile providers`
4. `test(mobile-hybrid): add remote_repositories_dto_parsing_test and update FE-MOCK-TO-BE-CONTRACT status`

---

## 7. Automated & Manual Verification Gate (Nghiệm thu Cuối LAB)

- **Automated Verification (`100%` Backend + Mobile):**
  ```powershell
  cd backend
  .\mvnw.cmd test

  cd ..\mobile
  flutter analyze
  flutter test
  ```
  - Backend: `100%` tests `Phase 1 → Phase 7` passed.
  - Mobile: `flutter analyze` (`No issues found!`) + `flutter test` (`100%` passed gồm `remote_repositories_dto_parsing_test.dart`).
- **Manual E2E Checklist trên máy LAB:**
  1. Khởi động `docker compose up -d` (`postgres` + `minio` đều `healthy`) và `.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"` (đặt `MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` nếu chạy Android Emulator).
  2. Chạy `flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080`.
  3. Đi trọn hành trình E2E: OTP `.edu.vn` → Chọn môn kỳ tới → Explore Feed & Search `Confirm-by-preview` → Chi tiết sách & Thả tim → Đăng sách 2 bước upload ảnh lên MinIO → Gian hàng 4 tab (`Ẩn` / `Đã bán` / `Thùng rác 30d` / `Khôi phục` / `Xóa vĩnh viễn` + kiểm tra MinIO Console) → Hồ sơ & Đánh giá → Bấm Tab Chat / Trung tâm An toàn kiểm tra 4 cụm Mock chạy bình thường.
- **Hard Stop:** Dừng hoàn toàn sau khi pass toàn bộ Gate, xuất `walkthrough.md` tổng kết kết quả LAB.
