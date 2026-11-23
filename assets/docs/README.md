# UniBook UI Design Kit — 76 Màn hình Độc lập (Light & Dark • `390 × 844 px`)

> **Phiên bản Unified Design System v2.0 (Academic Cloud & Ink + Midnight Academic Ink & Slate) • 100% Offline Ready**

Thư mục này chứa toàn bộ **76 màn hình giao diện độc lập** (mỗi màn hình gồm 1 bản Sáng `*.html` và 1 bản Tối `*-dark.html` đối xứng — tổng **152 file HTML**) thuộc 8 phân hệ của ứng dụng di động **UniBook Campus Exchange**, đã được đồng bộ hóa 100% theo tiêu chuẩn **UniBook Design System v2.0**:
- **Bảng màu hợp nhất (Light & Dark):**
  - *Light Mode (Academic Cloud & Ink):* `--brand-primary: #596CAD`, `--text-primary: #1E2438`, nền `#F7F8FC` / `#FFFFFF`.
  - *Dark Mode (Midnight Academic Ink & Slate):* nền `#0E121E` / `#151B2C`, chữ `#EDF0F7`, brand CTA `#596CAD`, brand accent `#7B8FD1` — tuyệt đối không dùng đen thuần `#000000`.
- **Khung & Điều hướng chuẩn hóa:** Toàn bộ 76 màn hình (Light & Dark) thống nhất viewport `390 × 844 px` (`rounded-[36px]`, Safe Area `54px` trên / `34px` dưới), Canonical Back Button `44 × 44 px` (`arrow_back`), và Canonical 5-Tab Bottom Navigation Bar (`explore`, `auto_awesome`, `add`, `chat_bubble`/`chat_bubble_outline`, `person`).
- **100% Offline-Ready Assets:** Sử dụng logo vector nội bộ [`unibook-logo.svg`](../brand/unibook-logo.svg) (Light), [`unibook-logo-dark.svg`](../brand/unibook-logo-dark.svg) (Dark), bộ **144 SVG Icons** tại [`assets/icons/`](../icons/index.html) (`138` UI icons + `6` semantic icons), ảnh tổng hợp [`unibook-ui-showcase.png`](../unibook-ui-showcase.png) (`3840 × 8475 px`, đầy đủ `76` cặp Sáng/Tối = `152` màn hình), và thẻ bìa giáo trình CSS/HTML cục bộ — **0 URL ảnh ngoài có nguy cơ hết hạn** khi mở ngoại tuyến hoặc import Figma.

## Cách xem & sử dụng để thiết kế UI
1. **Mở thư viện xem nhanh toàn bộ 76 màn hình (Light / Dark / So sánh 2-up):** Mở trực tiếp file [`index.html`](../index.html) bằng Chrome / Edge / Live Server để chuyển đổi giữa **Sáng / Tối / So sánh (2-up)** trên thanh header, duyệt theo 8 phân hệ, tìm kiếm, lọc theo 9 trạng thái (`Core`, `Modal`, `Success`, `Loading`, `Skeleton`, `Empty`, `Error`, `Safety`, `Offline`) và xem trước ở tỷ lệ `55%` / `70%` / `100%`.
2. **Mở riêng từng màn hình / Import vào Figma:** Mở bất kỳ file `.html` (Sáng) hoặc `*-dark.html` (Tối) nào trong `screens/light/01-*` … `08-*` hoặc `screens/dark/01-*` … `08-*`, hoặc thêm `?embed=1` vào cuối URL để xuất khung sạch đúng `390 × 844 px` cho plugin *Figma `html.to.design`*.
3. **Tài liệu quy chuẩn v2.0 & Dark Mode:** Xem chi tiết toàn bộ tokens Light & Dark, typography (`Plus Jakarta Sans` + `tabular-nums`), ma trận trạng thái và nhật ký đồng bộ tại [`DESIGN-SYSTEM.md`](./DESIGN-SYSTEM.md).

> **Quy ước file Dark Mode:** Mỗi file `*.html` trong bảng danh mục bên dưới đều có bản Dark Mode tương ứng nằm tại `screens/dark/<cùng phân hệ>/` với hậu tố `-dark.html` (ví dụ: `01-animated-brand-splash.html` ↔ `01-animated-brand-splash-dark.html`).

## Cấu trúc thư mục `assets/`

```text
assets/
├── index.html                 # Gallery Sáng / Tối / So sánh (2-up) — 76 màn hình
├── unibook-ui-showcase.png    # Poster tổng hợp 76 cặp Light/Dark = 152 màn hình (3840 × 8475 px)
├── brand/                     # unibook-logo.svg, unibook-logo-dark.svg, unibook-logo.png
├── docs/                      # DESIGN-SYSTEM.md, README.md
├── icons/                     # 138 UI icons (svg/) + 6 semantic icons (semantic/), manifest.json, index.html
└── screens/
    ├── light/                 # 76 màn hình Light (*.html)
    │   ├── 01-splash-onboarding/ … 08-notifications-settings-reviews/
    └── dark/                  # 76 màn hình Dark (*-dark.html), cùng 8 phân hệ
        ├── 01-splash-onboarding/ … 08-notifications-settings-reviews/
```

---

## Cấu trúc thư mục theo 8 phân hệ (76 màn hình)

### 01. Brand Splash & Onboarding (`01-splash-onboarding/` — 5 màn hình)
Màn hình khởi chạy thương hiệu có hiệu ứng (Animated Splash) và chuỗi giới thiệu 3 bước (Onboarding Carousel).

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-animated-brand-splash.html`](../screens/light/01-splash-onboarding/01-animated-brand-splash.html) | Màn hình Khởi động Thương hiệu (Animated Splash) | `Core` | Khởi chạy app -> Wordmark trượt lên + Logo rơi nảy đàn hồi (hỗ trợ phát lại) |
| 2 | [`02-brand-splash-launch.html`](../screens/light/01-splash-onboarding/02-brand-splash-launch.html) | Splash Khởi chạy & Khẩu hiệu Campus | `Core` | Màn hình chờ nhận diện thương hiệu UniBook • Campus Exchange |
| 3 | [`03-onboarding-1-transparency.html`](../screens/light/01-splash-onboarding/03-onboarding-1-transparency.html) | Onboarding 1/3: Xem rõ trang đánh dấu & đồ tặng kèm | `Core` | Giới thiệu tính năng minh bạch độ mới, trang highlight và quà tặng kèm |
| 4 | [`04-onboarding-2-next-sem-safety.html`](../screens/light/01-splash-onboarding/04-onboarding-2-next-sem-safety.html) | Onboarding 2/3: Gợi ý sách kỳ tới & Giao dịch an toàn | `Core` | Giới thiệu gợi ý sách theo môn học kỳ sau & cơ chế hẹn gặp / COD không cọc |
| 5 | [`05-onboarding-3-campus-verify.html`](../screens/light/01-splash-onboarding/05-onboarding-3-campus-verify.html) | Onboarding 3/3: Sẵn sàng kết nối & Cấp quyền | `Core` | Xin quyền thông báo gợi ý sách kỳ mới & điều hướng sang Xác minh sinh viên |

### 02. Onboarding & Xác minh Sinh viên (`02-auth-student-verification/` — 13 màn hình)
Chào mừng, đăng ký email .edu.vn / MSSV, OTP, dự phòng chụp Thẻ SV, đăng nhập lại, ngoại tuyến, khôi phục phiên/khóa OTP & cổng quyền `403`.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-welcome-campus-pitch.html`](../screens/light/02-auth-student-verification/01-welcome-campus-pitch.html) | Chào mừng & Giới thiệu Campus | `Core` | Bấm "Xác minh sinh viên ngay" hoặc "Đã có tài khoản? Đăng nhập" |
| 2 | [`02-email-mssv-input.html`](../screens/light/02-auth-student-verification/02-email-mssv-input.html) | Nhập Email Trường (.edu.vn) & MSSV | `Core` | Chọn trường, nhập email .edu.vn + MSSV -> Gửi OTP hoặc chụp Thẻ SV |
| 3 | [`03-otp-verification.html`](../screens/light/02-auth-student-verification/03-otp-verification.html) | Nhập mã xác minh OTP 6 chữ số | `Core` | Nhập 6 chữ số OTP kèm đếm ngược -> Hoàn tất xác minh sinh viên |
| 4 | [`04-verified-select-courses.html`](../screens/light/02-auth-student-verification/04-verified-select-courses.html) | Xác minh thành công & Chọn môn Kỳ 2 | `Success` | Chọn các môn học Kỳ 2 (2026–2027) để kích hoạt Auto-Match giáo trình |
| 5 | [`05-email-validation-error.html`](../screens/light/02-auth-student-verification/05-email-validation-error.html) | Lỗi định dạng Email không phải .edu.vn | `Error` | Nhập email ngoài trường -> Báo lỗi nhẹ & gợi ý chuyển sang chụp Thẻ SV |
| 6 | [`06-student-id-card-upload.html`](../screens/light/02-auth-student-verification/06-student-id-card-upload.html) | Tải ảnh mặt trước Thẻ sinh viên (Dự phòng) | `Modal` | Chụp mặt trước thẻ sinh viên, tự động che thông tin nhạy cảm -> Duyệt 24h |
| 7 | [`07-auth-offline-draft.html`](../screens/light/02-auth-student-verification/07-auth-offline-draft.html) | Xác minh khi Ngoại tuyến (Lưu tạm an toàn) | `Offline` | Mất mạng khi nhập email/MSSV -> Lưu bản nháp trên máy & nút Thử lại |
| 8 | [`08-returning-student-signin.html`](../screens/light/02-auth-student-verification/08-returning-student-signin.html) | Đăng nhập tài khoản sinh viên cũ | `Core` | Chọn trường, nhập email .edu.vn & MSSV để nhận OTP đăng nhập lại |
| 9 | [`09-otp-error-expired.html`](../screens/light/02-auth-student-verification/09-otp-error-expired.html) | Lỗi mã OTP không đúng / hết hạn | `Error` | OTP sai hoặc quá hạn 5 phút -> Hướng dẫn kiểm tra thư rác & gửi lại mã |
| 10 | [`10-id-card-pending-24h.html`](../screens/light/02-auth-student-verification/10-id-card-pending-24h.html) | Đang xét duyệt Thẻ sinh viên (24h — chỉ đọc) | `Loading` | Timeline xét duyệt 24h & chế độ xem trước giáo trình (chỉ đọc) |
| 11 | [`11-id-card-rejected-retry.html`](../screens/light/02-auth-student-verification/11-id-card-rejected-retry.html) | Ảnh Thẻ sinh viên bị từ chối (Chụp lại) | `Error` | Ảnh lóa sáng mất MSSV -> 3 mẹo chụp rõ hoặc chuyển sang email .edu.vn |
| 12 | [`12-session-expired-reauth-lockout.html`](../screens/light/02-auth-student-verification/12-session-expired-reauth-lockout.html) | Hết hạn Phiên & Khóa tạm OTP (Bảo toàn bản nháp) | `Error` | Phiên hết hạn (401) / sai OTP quá ngưỡng -> Đếm ngược khóa tạm `tabular-nums`, giữ ngữ cảnh & lối thoát tái xác thực / chụp Thẻ SV |
| 13 | [`13-unverified-action-gate-403-sheet.html`](../screens/light/02-auth-student-verification/13-unverified-action-gate-403-sheet.html) | Cổng Kiểm soát Quyền Sinh viên chưa Xác minh (403) | `Modal` | Chạm hành động cần Verified Student khi đang chỉ đọc -> Bottom Sheet 403 giải thích điều kiện, bảo toàn thao tác & dẫn tới xác minh |

### 03. Khám phá & Gợi ý Kỳ tới (`03-discovery-recommendations/` — 8 màn hình)
Trang chủ Marketplace, tìm kiếm & bộ lọc nâng cao, gợi ý tự động theo môn học, skeleton, rỗng & ngoại tuyến.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-home-explore-feed.html`](../screens/light/03-discovery-recommendations/01-home-explore-feed.html) | Trang chủ Khám phá giáo trình (Home Feed) | `Core` | Tab Khám phá -> Banner gợi ý kỳ tới, chip lọc nhanh & lưới 2 cột giáo trình |
| 2 | [`02-search-and-filter-sheet.html`](../screens/light/03-discovery-recommendations/02-search-and-filter-sheet.html) | Tìm kiếm & Bottom Sheet Bộ lọc nâng cao | `Modal` | Lọc hình thức bán/đổi/tặng, độ mới >85%, có quà kèm, cơ sở 1/2 |
| 3 | [`03-next-semester-recommendations.html`](../screens/light/03-discovery-recommendations/03-next-semester-recommendations.html) | Tab Gợi ý tự động cho Kỳ 2 (2026–2027) | `Core` | Gom sách tự động theo các mã môn đã đăng ký & nhắn hỏi 1 chạm |
| 4 | [`04-search-empty-notify.html`](../screens/light/03-discovery-recommendations/04-search-empty-notify.html) | Không tìm thấy giáo trình & Bật thông báo | `Empty` | Chưa có sách khớp mã môn -> Nút nhận thông báo khi có sách & môn gợi ý |
| 5 | [`05-home-loading-skeleton.html`](../screens/light/03-discovery-recommendations/05-home-loading-skeleton.html) | Khung xương tải dữ liệu Khám phá (CLS=0) | `Skeleton` | Shimmer giữ nguyên kích thước thẻ lưới & bottom navigation thực |
| 6 | [`06-new-campus-empty-launch.html`](../screens/light/03-discovery-recommendations/06-new-campus-empty-launch.html) | Cổng trường mới mở (0 sách đăng) | `Empty` | Trường mới mở cổng -> Kêu gọi đăng cuốn giáo trình đầu tiên & mời bạn bè |
| 7 | [`07-no-next-semester-courses-empty.html`](../screens/light/03-discovery-recommendations/07-no-next-semester-courses-empty.html) | Chưa chọn môn học kỳ tới (Empty State) | `Empty` | Tab Gợi ý kỳ tới khi chưa thiết lập môn -> CTA chọn môn học kỳ sau |
| 8 | [`08-discovery-offline-cache.html`](../screens/light/03-discovery-recommendations/08-discovery-offline-cache.html) | Khám phá ngoại tuyến (Cache / Cần mạng) | `Offline` | Phân tách sách đã lưu offline (100%) & sách cần mạng (làm mờ 50%) |

### 04. Chi tiết Sách & Minh bạch (`04-book-detail-transparency/` — 7 màn hình)
Chi tiết độ mới/trang highlight/quà kèm, trình soi trang đánh dấu, sách đã thả tim, đã bán, gỡ `404`/lỗi từng phần & chế độ đọc offline.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-book-detail-transparent.html`](../screens/light/04-book-detail-transparency/01-book-detail-transparent.html) | Chi tiết giáo trình minh bạch (Độ mới, Highlight, Quà) | `Core` | Xem % độ mới, danh sách trang đánh dấu, đồ tặng kèm & uy tín người bán |
| 2 | [`02-highlight-page-inspector.html`](../screens/light/04-book-detail-transparency/02-highlight-page-inspector.html) | Trình soi nét trang Highlight (Zoom 1.5×) | `Modal` | Soi nét bút đánh dấu trên nền tối chống chói & báo sai lệch thông tin |
| 3 | [`03-saved-favorites-list.html`](../screens/light/04-book-detail-transparency/03-saved-favorites-list.html) | Danh sách Sách đã thả tim (3) | `Core` | Quản lý sách yêu thích, trạng thái còn hàng & nút nhắn tin ngay |
| 4 | [`04-book-detail-loading-skeleton.html`](../screens/light/04-book-detail-transparency/04-book-detail-loading-skeleton.html) | Khung xương tải Chi tiết sách (CLS=0) | `Skeleton` | Skeleton khớp chính xác ảnh bìa & khối thông tin minh bạch |
| 5 | [`05-book-sold-alternative-match.html`](../screens/light/04-book-detail-transparency/05-book-sold-alternative-match.html) | Sách đã bán & Gợi ý thay thế cùng mã môn CO2003 | `Error` | Sách đã hết -> Làm mờ thông tin cũ & gợi ý các cuốn CO2003 đang mở bán |
| 6 | [`06-book-detail-offline-readonly.html`](../screens/light/04-book-detail-transparency/06-book-detail-offline-readonly.html) | Xem Chi tiết sách Ngoại tuyến (Read-only) | `Offline` | Xem offline dữ liệu đã lưu (highlight, quà kèm), khóa nút gửi chat |
| 7 | [`07-book-removed-404-and-partial-error.html`](../screens/light/04-book-detail-transparency/07-book-removed-404-and-partial-error.html) | Giáo trình đã gỡ (404) & Lỗi tải từng phần | `Error` | Tin đã xóa (404) -> Gợi ý sách thay thế cùng Course Code; lỗi từng khối (ảnh/đánh giá) -> Giữ dữ liệu hợp lệ & nút Thử tải lại mục lỗi |

### 05. Đăng sách, Đổi 1–1 & Gian hàng (`05-book-listing-swap/` — 11 màn hình)
Luồng đăng sách 2 bước, chế độ trao đổi 1–1 & tặng 0đ, sửa/ẩn/xóa tin, thùng rác 30 ngày & hoàn tác 8s, bản nháp ngoại tuyến & đã bán.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-listing-step1-basic-info.html`](../screens/light/05-book-listing-swap/01-listing-step1-basic-info.html) | Đăng sách Bước 1/2: Ảnh, Mã môn & Khung giá gợi ý | `Core` | Tải ảnh thật bìa/trang highlight, chọn mã môn & xem khung giá gợi ý |
| 2 | [`02-listing-step2-condition-gifts.html`](../screens/light/05-book-listing-swap/02-listing-step2-condition-gifts.html) | Đăng sách Bước 2/2: Độ mới, Highlight & Quà kèm | `Core` | Chọn % độ mới, gắn tag chương/trang highlight, quà kèm & điểm giao nhận |
| 3 | [`03-listing-success-auto-match.html`](../screens/light/05-book-listing-swap/03-listing-success-auto-match.html) | Đăng sách thành công & Tự động khớp SV kỳ tới | `Success` | Xác nhận tin đã lên kệ & tự động gợi ý tới sinh viên học môn MT1005 |
| 4 | [`04-listing-step1-validation-error.html`](../screens/light/05-book-listing-swap/04-listing-step1-validation-error.html) | Đăng sách Bước 1: Lỗi thiếu ảnh thật & mã môn | `Error` | Thiếu ảnh bìa hoặc mã môn -> Cảnh báo inline đỏ dịu & khóa nút tiếp tục |
| 5 | [`05-listing-step2-upload-progress.html`](../screens/light/05-book-listing-swap/05-listing-step2-upload-progress.html) | Đăng sách Bước 2: Modal tiến trình nén & tải ảnh | `Loading` | Modal hiển thị % nén WebP & trạng thái khớp môn học tự động |
| 6 | [`06-listing-step2-offline-draft.html`](../screens/light/05-book-listing-swap/06-listing-step2-offline-draft.html) | Đăng sách Bước 2: Bảo toàn Bản nháp Ngoại tuyến | `Offline` | Đứt mạng khi đăng -> Lưu toàn bộ ảnh & tag vào Local Draft, nút thử lại |
| 7 | [`07-listing-step1-swap-freebie-mode.html`](../screens/light/05-book-listing-swap/07-listing-step1-swap-freebie-mode.html) | Đăng sách Bước 1: Chế độ Trao đổi sách & Tặng 0đ | `Core` | Chọn tab Trao đổi / Tặng 0đ, môn muốn đổi lấy & thiết lập bù trừ ±15k |
| 8 | [`08-propose-book-swap-sheet.html`](../screens/light/05-book-listing-swap/08-propose-book-swap-sheet.html) | Bottom Sheet Đề xuất đổi giáo trình 1–1 | `Modal` | Chọn 1 cuốn trong gian hàng để so sánh & gửi thẻ đề xuất đổi vào Chat |
| 9 | [`09-edit-listing-hide-delete-modal.html`](../screens/light/05-book-listing-swap/09-edit-listing-hide-delete-modal.html) | Chỉnh sửa tin đăng & Sheet Tạm ẩn / Xóa tin | `Modal` | Chỉnh ảnh, tag highlight, giá bán & bottom sheet Tạm ẩn / Xóa tin đăng |
| 10 | [`10-my-listings-drafts-and-sold.html`](../screens/light/05-book-listing-swap/10-my-listings-drafts-and-sold.html) | Gian hàng của tôi: Tab Bản nháp & Đã bán/Đổi | `Core` | Mở lại bản nháp offline để đăng tiếp hoặc xem lịch sử đã bán/đổi |
| 11 | [`11-my-listings-trash-undo-restore.html`](../screens/light/05-book-listing-swap/11-my-listings-trash-undo-restore.html) | Thùng rác Tin đăng (30 ngày) & Hoàn tác 8s | `Core` | Snackbar Hoàn tác 8s (Tier 1), danh sách tin xóa mềm còn hạn 30 ngày (`tabular-nums`), khôi phục (Tier 2) hoặc xóa vĩnh viễn (Tier 3) |

### 06. Chat An toàn, Anti-Scam & COD (`06-safe-chat-cod-handover/` — 16 màn hình)
Hộp thư, chat ghim sách, lá chắn chặn STK/QR, thẻ đổi 1–1 hai chiều, hẹn điểm tại trường & xử lý đổi/hủy/vắng mặt, COD đồng kiểm & hoàn trả `0đ`, xác nhận ma sát nhẹ & báo cáo sai lệch.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-inbox-and-course-assistant.html`](../screens/light/06-safe-chat-cod-handover/01-inbox-and-course-assistant.html) | Hộp thư Tin nhắn & Trợ lý Gợi ý học phần | `Core` | Thẻ trợ lý gợi ý sách kỳ tới & danh sách hội thoại gắn mã môn học |
| 2 | [`02-safe-chat-pinned-book.html`](../screens/light/06-safe-chat-cod-handover/02-safe-chat-pinned-book.html) | Khung Chat An toàn có Ghim giáo trình CO2003 | `Core` | Thanh ghim thông tin sách cố định trên đầu & nút chốt hẹn trường / COD |
| 3 | [`03-anti-scam-guardrail-alert.html`](../screens/light/06-safe-chat-cod-handover/03-anti-scam-guardrail-alert.html) | Lá chắn Anti-Scam thời gian thực (Chặn STK/QR) | `Safety` | Phát hiện STK/QR đòi cọc -> Gắn cờ tin nhắn, bật cảnh báo Level 3 |
| 4 | [`04-campus-meetup-picker-sheet.html`](../screens/light/06-safe-chat-cod-handover/04-campus-meetup-picker-sheet.html) | Bottom Sheet Chọn điểm hẹn an toàn tại Campus | `Modal` | Chọn Thư viện CS1 / Sảnh A1 / Căng-tin KTX & khung giờ gửi thẻ hẹn |
| 5 | [`05-campus-meetup-confirmed-handover.html`](../screens/light/06-safe-chat-cod-handover/05-campus-meetup-confirmed-handover.html) | Lịch hẹn đã xác nhận & Xác nhận nhận sách | `Core` | Thẻ lịch hẹn đã xác nhận & CTA mở đánh giá sau khi kiểm tra sách |
| 6 | [`06-inbox-loading-skeleton.html`](../screens/light/06-safe-chat-cod-handover/06-inbox-loading-skeleton.html) | Khung xương tải Hộp thư Tin nhắn (CLS=0) | `Skeleton` | Shimmer 1:1 cho thẻ trợ lý học phần và các dòng hội thoại |
| 7 | [`07-inbox-empty-state.html`](../screens/light/06-safe-chat-cod-handover/07-inbox-empty-state.html) | Hộp thư trống (Chưa có cuộc trò chuyện) | `Empty` | Hướng dẫn người dùng mới khám phá sách hoặc xem gợi ý kỳ tới |
| 8 | [`08-chat-offline-retry-queue.html`](../screens/light/06-safe-chat-cod-handover/08-chat-offline-retry-queue.html) | Chat Ngoại tuyến: Hàng đợi gửi tin & Thử lại 1 chạm | `Offline` | Mất sóng khi hẹn -> Lưu tin vào hàng đợi nội bộ & nút Thử gửi lại |
| 9 | [`09-cod-shipping-setup-sheet.html`](../screens/light/06-safe-chat-cod-handover/09-cod-shipping-setup-sheet.html) | Bottom Sheet Thiết lập giao nhận COD đồng kiểm | `Modal` | Nhập địa chỉ KTX, chọn đơn vị vận chuyển & bật bắt buộc đồng kiểm mở hộp |
| 10 | [`10-cod-tracking-inspection-chat.html`](../screens/light/06-safe-chat-cod-handover/10-cod-tracking-inspection-chat.html) | Chat: Thẻ vận đơn COD & Xác nhận đồng kiểm mở hộp | `Core` | Theo dõi vận đơn COD, nhắc cấm chuyển cọc trước & xác nhận đồng kiểm |
| 11 | [`11-seller-meetup-approval-buyer-rating.html`](../screens/light/06-safe-chat-cod-handover/11-seller-meetup-approval-buyer-rating.html) | Góc nhìn Người bán: Duyệt lịch hẹn & Đánh giá người mua | `Core` | Người bán chấp nhận / đổi giờ / hủy lịch hẹn & đánh giá 2 chiều |
| 12 | [`12-report-inaccurate-listing.html`](../screens/light/06-safe-chat-cod-handover/12-report-inaccurate-listing.html) | Phản ánh sai lệch thông tin giáo trình (Kiểm duyệt 2h) | `Safety` | Chọn lý do sai % độ mới / sách photo lậu & gửi ảnh đối chiếu BQT |
| 13 | [`13-swap-proposal-chat-card-states.html`](../screens/light/06-safe-chat-cod-handover/13-swap-proposal-chat-card-states.html) | Chat: Thẻ Đề xuất Đổi 1–1 Hai chiều & Đa trạng thái | `Core` | Hiển thị thẻ đổi 1–1 hai chiều (Chờ / Chấp nhận / Counter-offer / Thu hồi / Hết hàng) với nút đổi cuốn khác chống kẹt |
| 14 | [`14-campus-meetup-reschedule-cancel-noshow.html`](../screens/light/06-safe-chat-cod-handover/14-campus-meetup-reschedule-cancel-noshow.html) | Ngoại lệ Lịch hẹn Campus: Đổi giờ, Hủy & Báo vắng mặt | `Core` | Đổi giờ/điểm hẹn an toàn, hủy lịch hẹn mở lại tin, hoặc báo No-show quá giờ (`tabular-nums`) |
| 15 | [`15-cod-co-inspection-reject-return.html`](../screens/light/06-safe-chat-cod-handover/15-cod-co-inspection-reject-return.html) | COD Đồng kiểm: Từ chối nhận & Hoàn trả hàng 0đ | `Safety` | Chọn lý do sai độ mới/thiếu quà/photo lậu, đính kèm tối đa 3 ảnh đối chiếu & hoàn trả 0đ (không mất cọc) |
| 16 | [`16-handover-friction-confirm-modal.html`](../screens/light/06-safe-chat-cod-handover/16-handover-friction-confirm-modal.html) | Modal Xác nhận Ma sát nhẹ Giao nhận | `Modal` | Tóm tắt hậu quả giao dịch, checklist kiểm tra đồng kiểm/bàn giao trước khi mở khóa CTA xác nhận cuối (Tier 3) |

### 07. Hồ sơ, Uy tín & Báo cáo (`07-profile-reputation-safety/` — 10 màn hình)
Hồ sơ cá nhân, gian hàng đang mở, đánh giá 5 sao, báo cáo & chặn lừa đảo, hồ sơ công khai & cài đặt môn kỳ tới.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-student-profile-hub.html`](../screens/light/07-profile-reputation-safety/01-student-profile-hub.html) | Hồ sơ Sinh viên & Menu trung tâm Cá nhân | `Core` | Tab Cá nhân -> Xem uy tín 4.9★, thống kê Đang đăng/Đã bán/Thả tim |
| 2 | [`02-my-listings-active.html`](../screens/light/07-profile-reputation-safety/02-my-listings-active.html) | Gian hàng của tôi: Tab Đang mở bán | `Core` | Quản lý tin đang mở bán với nút Đánh dấu đã bán/đổi & Chỉnh sửa |
| 3 | [`03-rate-seller-5-stars.html`](../screens/light/07-profile-reputation-safety/03-rate-seller-5-stars.html) | Đánh giá giao dịch 5 sao sau khi nhận sách | `Core` | Chấm sao, chọn thẻ tag nhanh (Đúng giờ, Sách đúng mô tả) & bình luận |
| 4 | [`04-report-and-block-scammer.html`](../screens/light/07-profile-reputation-safety/04-report-and-block-scammer.html) | Báo cáo & Chặn tài khoản đòi chuyển khoản cọc | `Safety` | Tự động đính kèm bằng chứng đoạn chat chứa STK/QR & chặn tức thì |
| 5 | [`05-report-confirmed-protected.html`](../screens/light/07-profile-reputation-safety/05-report-confirmed-protected.html) | Xác nhận Đã gửi báo cáo & Bảo vệ an toàn (2h) | `Success` | Xác nhận đã chặn người vi phạm & BQT xử lý trong vòng 2 giờ |
| 6 | [`06-public-seller-profile.html`](../screens/light/07-profile-reputation-safety/06-public-seller-profile.html) | Hồ sơ Công khai của Người bán (4.9★) | `Core` | Xem uy tín xác minh SV, tỉ lệ phản hồi & các sách người bán đang đăng |
| 7 | [`07-next-semester-courses-settings.html`](../screens/light/07-profile-reputation-safety/07-next-semester-courses-settings.html) | Cài đặt Môn học Kỳ 2 (Zero Cold Start) | `Core` | Thêm/xóa mã môn học kỳ tới để cập nhật gợi ý giáo trình tự động |
| 8 | [`08-profile-loading-skeleton.html`](../screens/light/07-profile-reputation-safety/08-profile-loading-skeleton.html) | Khung xương tải Hồ sơ cá nhân (CLS=0) | `Skeleton` | Skeleton giữ đúng bố cục thẻ sinh viên, thống kê và danh sách menu |
| 9 | [`09-new-member-profile-empty.html`](../screens/light/07-profile-reputation-safety/09-new-member-profile-empty.html) | Hồ sơ Thành viên mới (Gian hàng trống) | `Empty` | Sinh viên mới xác minh chưa có sách đăng -> CTA Đăng sách ngay |
| 10 | [`10-profile-offline-cache.html`](../screens/light/07-profile-reputation-safety/10-profile-offline-cache.html) | Hồ sơ Ngoại tuyến (Bộ nhớ cục bộ Cache) | `Offline` | Xem hồ sơ và danh sách đã lưu ngoại tuyến khi mất kết nối |

### 08. Thông báo, Cài đặt & Đánh giá (`08-notifications-settings-reviews/` — 6 màn hình)
Trung tâm thông báo có lọc chưa đọc & trạng thái rỗng/nhật ký hoạt động, cài đặt hệ thống & chuyển cơ sở (bán kính 2km), bảo mật phiên & quyền riêng tư dữ liệu, trung tâm an toàn & tất cả đánh giá.

| STT | File giao diện | Tên màn hình | Trạng thái | Luồng tương tác |
| :---: | :--- | :--- | :---: | :--- |
| 1 | [`01-notifications-center.html`](../screens/light/08-notifications-settings-reviews/01-notifications-center.html) | Trung tâm Thông báo (Lọc Chưa đọc) | `Core` | Thông báo khớp sách kỳ tới, lịch hẹn campus, nhắc đồng kiểm & lọc chưa đọc |
| 2 | [`02-app-settings-campus-switcher.html`](../screens/light/08-notifications-settings-reviews/02-app-settings-campus-switcher.html) | Cài đặt Hệ thống & Chuyển cơ sở trường (2km) | `Core` | Chuyển cơ sở ưu tiên (CS1 / CS2 bán kính 2km), thông báo & đăng xuất |
| 3 | [`03-safety-center-blocked-accounts.html`](../screens/light/08-notifications-settings-reviews/03-safety-center-blocked-accounts.html) | Trung tâm An toàn & Tài khoản đã chặn | `Safety` | Quản lý tài khoản đã chặn (2) & 3 nguyên tắc vàng giao dịch tại campus |
| 4 | [`04-all-student-reviews.html`](../screens/light/08-notifications-settings-reviews/04-all-student-reviews.html) | Tất cả Đánh giá từ Sinh viên (18 đánh giá • 4.9★) | `Core` | Phân bố sao đánh giá 4.9★ & bình luận chi tiết từ sinh viên đã mua/đổi |
| 5 | [`05-security-sessions-privacy-data.html`](../screens/light/08-notifications-settings-reviews/05-security-sessions-privacy-data.html) | Bảo mật Phiên đăng nhập & Quyền riêng tư Dữ liệu | `Core` | Quản lý thiết bị đang đăng nhập, đăng xuất từ xa (Tier 2), xuất dữ liệu & yêu cầu xóa tài khoản (Tier 3) |
| 6 | [`06-notifications-empty-and-activity-log.html`](../screens/light/08-notifications-settings-reviews/06-notifications-empty-and-activity-log.html) | Thông báo Trống & Nhật ký Hoạt động | `Empty` | Trạng thái chưa có thông báo mới kèm CTA khám phá sách kỳ tới & nhật ký lịch sử hoạt động |
