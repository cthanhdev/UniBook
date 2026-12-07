# UniBook Mobile (`mobile/`)

Ứng dụng Flutter (`unibook_mobile`, **76/76 màn hình Light & Dark**) vận hành theo **Hybrid Mode**: hỗ trợ chạy độc lập 100% offline qua Mock Harness (`USE_MOCK_API=true`, mặc định) hoặc kết nối trực tiếp vào **Spring Boot 3.4.3 + PostgreSQL 16 + MinIO** (`USE_MOCK_API=false`) cho `6` cụm dữ liệu lõi.

## 1. Kiến trúc Hybrid (`6 Remote + 4 Mock`)

| Cụm Repository | Trạng thái với `USE_MOCK_API=false` | Ghi chú |
| :--- | :--- | :--- |
| `splash` (`M-APP-01`), `auth` (`M-AUTH-01..08`), `discovery` (`M-DISC-01..04`, `M-PROF-05`) | **`Remote*Repository`** (`Dio` + `FlutterSecureStorage`) | Tự gắn JWT Bearer, single-flight refresh `401`, upload Thẻ SV private bucket (`15s` timeout) |
| `book_detail` (`M-BOOK-01..04`), `listing_wizard` (`M-LIST-01..02`, `M-LIST-04`), `profile_storefront` (`M-PROF-01..02`, `M-PROF-04`) | **`Remote*Repository`** (`Dio` + MinIO PUT) | Upload ảnh giáo trình song song có progress `%`, `CancelToken`, và timeout cứng `15s` |
| `safe_chat`, `handover`, `safety`, `settings_notifications` | **`Mock*Repository`** | Giữ nguyên Mock ngoài phạm vi LAB để điều hướng toàn app không lỗi |

## 2. Chạy ứng dụng

### Chế độ A — Mock Offline (mặc định, không cần Backend)

```sh
cd mobile
flutter pub get
flutter run -d android
```

- **Mã OTP Mock:** `123456` (hợp lệ), `000000` (hết hạn), hoặc nhập sai `5` lần để test khóa `15:00`.
- **Motion & Mock Lab:** trong bản debug (`kDebugMode`), mở route `/dev/components` để bật/tắt `Reduce Motion`, `Glass Blur (PERF-05)` và tiêm lỗi giả lập (`Offline`, `401`, `403`, `Timeout 15s`, `OTP Lockout`).

### Chế độ B — Hybrid Real Backend (`USE_MOCK_API=false`)

Trước khi chạy, đảm bảo đã bật `docker compose up -d` và Spring Boot (`profile=lab`) trong `backend/` (xem [`../backend/README.md`](../backend/README.md)).

```sh
cd mobile

# Android Emulator (10.0.2.2 trỏ về localhost của máy host; đặt MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000 ở backend/.env)
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Chrome / Windows / macOS Desktop
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://localhost:8080
```

- Các biến `--dart-define` được quản lý tập trung tại `lib/core/network/api_config.dart` (`USE_MOCK_API` mặc định `true`, `API_BASE_URL` mặc định `http://10.0.2.2:8080`).

## 3. Kiểm thử & Phân tích Tĩnh

```sh
cd mobile
flutter analyze
flutter test
```

Kết quả mong đợi: `No issues found!` và **`191/191` tests passed** trên `17` file test (bao gồm kiểm thử đơn vị `ApiClient` single-flight `401`/mapping lỗi HTTP & timeout `15s`, parsing DTO + Hybrid switch, WCAG 2.2 AA contrast, touch targets `>= 48 × 48 dp`, và luồng widget toàn bộ 11 cụm).
