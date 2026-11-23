# UniBook Design System v2.0 — Unified Academic Cloud & Ink

> Tiêu chuẩn giao diện hợp nhất phiên bản **v2.0** cho toàn bộ **76 màn hình độc lập (`390 × 844 px` — 76 Light + 76 Dark = 152 file HTML)** của ứng dụng di động **UniBook Campus Exchange** (nguồn gốc Stitch Project `13414493714440656526` và bộ mở rộng Anti-Stuck & Rollback, đã chuẩn hóa đồng bộ 100% token, thành phần điều hướng và tài nguyên ngoại tuyến).

---

## 1. Logo & Tài nguyên Thương hiệu (Brand Assets)

| Tài nguyên | Đường dẫn | Quy cách & Phạm vi sử dụng |
| :--- | :--- | :--- |
| **Master Vector App Icon** | [`unibook-logo.svg`](../brand/unibook-logo.svg) | `1024 × 1024 px` — Squircle chuẩn iOS nền `#E8ECF7`, viền hairline `#D8DEEE`, tách 2 layer `#app-icon-bg` và `#emblem` (đám mây học thuật + sách mở). |
| **Master Vector App Icon (Dark)** | [`unibook-logo-dark.svg`](../brand/unibook-logo-dark.svg) | `1024 × 1024 px` — Cùng hình học với bản Light: `#app-icon-bg` nền `#1C2338` viền `#2F3A57`, `#cloud` nền `#202945` viền `#7B8FD1`, `#book-fill` `#151B2C`, `#book-outline`/`#book-spine` `#7B8FD1`, `#book-pages-accent`/`#bookmark-ribbon` `#E8A990`. |
| **Raster Export (PNG)** | [`unibook-logo.png`](../brand/unibook-logo.png) | `1024 × 1024 px` (RGBA) — Bản xuất kiểm tra app icon & store preview. |

### Quy tắc áp dụng thống nhất
- Toàn bộ các màn hình **Splash (`01-01`, `01-02`)**, **Onboarding (`01-03..05`)**, **Welcome (`02-01`)**, và **Header Khám phá (`03-01`, `03-05..08`)** đều nhúng trực tiếp file cục bộ `../../../brand/unibook-logo.svg`.
- **Cấm dùng inline `<svg>` logo cũ** (bản bookmark đè gáy sách hoặc icon sách đóng `24 × 24` sinh tự động).
- Kích thước chuẩn:
  - **Splash / Hero:** `80 × 80 px` (`w-20 h-20 rounded-[20px] shadow-card`) hoặc `96 × 96 px` ở Animated Splash.
  - **Navigation Header:** `36 × 36 px` (`w-9 h-9 rounded-[10px] flex-shrink-0`).

---

## 2. Nguyên tắc Thiết kế Cốt lõi (Design Principles)

1. **Pastel Surfaces, High-Contrast Inks:** Tuyệt đối **không sử dụng đen thuần `#000000`** (`#000`, `bg-black`, `text-black`). Mọi văn bản chính và icon đường nét dùng **Deep Navy Ink (`#1E2438`)**; mọi lớp phủ mờ (modal backdrop, scrim, hover tint) dùng `#1E2438` kèm độ trong suốt (ví dụ `bg-[#1E2438]/30`, `bg-[#1E2438]/60`, `rgba(30, 36, 56, 0.08)`).
2. **Academic Precision:** Toàn bộ dữ liệu số — giá bán (`45.000đ`), `%` độ mới (`92%`), đánh giá sao (`4.9★`), mã số sinh viên (MSSV), bộ đếm ngược OTP (`01:45`), số trang và số lượng tin — **bắt buộc** dùng `tabular-nums` (`font-variant-numeric: tabular-nums`). Tên giáo trình giới hạn tối đa 2 dòng (`line-clamp-2`).
3. **Campus Safety First:** Cảnh báo chống lừa đảo chuyển khoản cọc (Anti-Scam Guardrail) luôn nổi bật ở **Elevation Level 3** với nền `#FDE8E8`, viền `1.5px solid #B42318`, chữ `#912018`.
4. **No Fake System Chrome:** Không vẽ thanh trạng thái giả (giờ, pin, Wi-Fi), tai thỏ/Dynamic Island hay home indicator cứng; luôn tôn trọng tuyệt đối vùng an toàn trên `54px` và đáy `34px`.
5. **100% Offline-First Assets:** Không phụ thuộc URL ảnh ngoài có nguy cơ hết hạn khi chạy ngoại tuyến hoặc import vào Figma.

---

## 3. Bảng màu Chuẩn (Unified Color Tokens)

> [!IMPORTANT]
> Phiên bản **v2.0** hợp nhất toàn bộ **76 màn hình** (152 file HTML Light & Dark) về một cặp màu thương hiệu & mực chính duy nhất: **`--brand-primary: #596CAD`** (thay thế hoàn toàn alias Stitch M3 `#405393`) và **`--text-primary: #1E2438`** (thay thế hoàn toàn `#151b2e`).

### 3.1. Canvas, Surface & Brand

| Token | Hex | Vai trò sử dụng |
| :--- | :--- | :--- |
| `--bg-canvas` | `#F7F8FC` | Nền màn hình chính (**Cloud Mist**) |
| `--surface-card` | `#FFFFFF` | Nền thẻ nội dung, bottom sheet, card sách |
| `--surface-subtle` | `#F0F3FA` | Nền thanh segment, ô tìm kiếm phụ, badge trung tính |
| `--brand-primary` | `#596CAD` | Nút CTA chính, tab đang chọn, nút `+` trung tâm, icon nhấn mạnh, viền focus |
| `--brand-primary-pressed` | `#485994` | Trạng thái nhấn / hover của nút chính |
| `--brand-primary-soft` | `#E8ECF7` | Nền chip đã chọn, nút phụ, tag mã môn học, nền Logo Squircle |

### 3.2. Typography Ink, Borders & Overlays

| Token | Hex / Value | Vai trò sử dụng |
| :--- | :--- | :--- |
| `--text-primary` | `#1E2438` | Chữ chính, tiêu đề, giá tiền, icon chính (**Deep Navy Ink**) |
| `--text-secondary` | `#5A627A` | Phụ đề, mô tả, metadata (**Slate Navy**) |
| `--text-muted` | `#6E768F` | Placeholder, timestamp, nhãn tab chưa chọn |
| `--border-default` | `#D8DEEE` | Viền input, nút outline, thanh phân cách nhấn |
| `--border-subtle` | `#ECEFF7` | Viền hairline `1px` quanh khung viewport, card trắng và Bottom Nav |
| `--overlay-light` | `rgba(30, 36, 56, 0.05)` – `0.10` | Hiệu ứng hover/active tinh tế (thay thế `bg-black/5`, `bg-black/10`) |
| `--overlay-scrim` | `rgba(30, 36, 56, 0.30)` – `0.60` | Lớp nền tối mờ phía sau Bottom Sheet / Modal (thay thế `bg-black/30`, `bg-black/60`) |

### 3.3. Semantic Pastel Pairs (WCAG AA/AAA)

| Nhóm ngữ nghĩa | Nền (Background) | Chữ (Text) | Icon / Viền nhấn | Ngữ cảnh sử dụng |
| :--- | :--- | :--- | :--- | :--- |
| **Mint (Xác minh & An toàn)** | `#E3F1E8` (`--accent-mint-soft`) | `#194D33` (`--badge-mint-text`) | `#B9D9C5` (`--accent-mint`) | Huy hiệu **Đã xác minh SV**, hoàn tất giao dịch, trạng thái an toàn |
| **Peach (Quà kèm & Đổi sách)** | `#F7E3D8` (`--accent-peach-soft`) | `#5C2B1B` (`--badge-peach-text`) | `#E8A990` (`--accent-peach`) | **Đồ tặng kèm**, **Đã đổi sách**, badge chưa đọc, trạng thái offline cache |
| **Sand (Highlight & Nháp)** | `#FBF5E8` (`--accent-sand-soft`) | `#4A3B18` (`--badge-sand-text`) | `#E7D3AA` (`--accent-sand`) | **Trang đã highlight**, ghi chú sách, bản nháp ngoại tuyến, empty accent |
| **Alert (Cảnh báo & Lỗi)** | `#FDE8E8` (`--alert-bg`) | `#912018` (`--alert-text`) | `#B42318` (`--alert-border`) | **Lá chắn Anti-Scam**, báo cáo vi phạm, lỗi xác thực, nút hủy/xóa |

### 3.4. Hệ thống Độ sâu (Elevation & Ink-Tinted Shadows)
- **Level 0 (Canvas Base):** Nền phẳng `#F7F8FC`, có thể điểm xuyết 2 dải sáng radial pastel rất nhẹ (`rgba(152, 168, 210, 0.15)` và `rgba(232, 169, 144, 0.12)`) ở vùng trên.
- **Level 1 (Content Cards):** Nền `#FFFFFF`, viền `1px solid #ECEFF7`, bóng `0 4px 16px rgba(30, 36, 56, 0.05)`.
- **Level 2 (Sticky Headers & Bottom Nav):** Nền `rgba(255, 255, 255, 0.94)` + `backdrop-filter: blur(16px)`, bóng ngược `0 -4px 20px rgba(30, 36, 56, 0.06)`.
- **Level 3 (Anti-Scam Alerts & Floating CTAs):** Bóng `0 8px 24px rgba(30, 36, 56, 0.10)` hoặc bóng nút nổi trung tâm `0 6px 16px rgba(89, 108, 173, 0.32)`.

---

## 4. Typography (**Plus Jakarta Sans**)

Font duy nhất trên toàn ứng dụng: **`Plus Jakarta Sans`** (`400`, `500`, `600`, `700`, `800`). Bộ icon: **Google Material Symbols Outlined** (`opsz 24`, `wght 500`).

| Role | Size / Line-Height | Weight | Letter Spacing | Quy tắc áp dụng |
| :--- | :--- | :---: | :--- | :--- |
| `display-hero` | `24px / 32px` | `700` (Bold) | `-0.02em` | Màn hình Splash, Welcome, Onboarding Hero |
| `screen-title` | `20px / 28px` | `700` (Bold) | `-0.015em` | Tiêu đề chính mỗi màn (tối đa 1/màn) |
| `section-header` | `16px / 22px` | `600` (SemiBold) | `-0.01em` | Tiêu đề phân mục, tiêu đề Bottom Sheet |
| `button-primary` | `15px / 20px` | `600` (SemiBold) | `0` | Nhãn nút CTA chính |
| `price-exchange` | `15px / 20px` | `700` (Bold) | `-0.01em` | Giá tiền / hình thức đổi — **bắt buộc `tabular-nums`** |
| `card-title` | `14px / 20px` | `600` (SemiBold) | `0` | Tên giáo trình — **bắt buộc `line-clamp-2`** |
| `body-regular` | `14px / 20px` | `400` (Regular) | `0` | Nội dung mô tả, tin nhắn chat, hướng dẫn |
| `button-destructive` | `14px / 20px` | `600` (SemiBold) | `0` | Nút báo cáo, chặn, tạm ẩn/xóa tin |
| `badge-metadata` | `12px / 16px` | `600` (SemiBold) | `0` | Pill badge trạng thái, filter chips, mã môn học |
| `caption-timestamp` | `11px / 14px` | `500` (Medium) | `0.01em` | Giờ gửi tin, nhãn bottom tab, ghi chú phụ |

### Quy chuẩn bắt buộc `tabular-nums`
```css
.tabular-nums,
.tabular-numbers {
  font-variant-numeric: tabular-nums;
}
```
Áp dụng bắt buộc trên **tất cả 76 màn hình** cho: giá tiền (`45.000đ`, `0đ`, `±15.000đ`), `%` độ mới (`92%`, `85%`), điểm sao (`4.9★`), MSSV (`2112345`), mã vận đơn/hồ sơ (`#UB-902`), đếm ngược OTP/lockout (`01:59`), hoàn tác `8s` / hạn Thùng rác `30 ngày`, số trang highlight (`tr. 42–48`), và mọi bộ đếm số lượng.

---

## 5. Khung Viewport, Safe Area & Bo góc (Layout & Geometry)

- **Kích thước Viewport chuẩn:** `390 × 844 px` (iOS Portrait).
- **Khung ngoài thống nhất (76/76 màn hình):** `rounded-[36px]` + viền hairline `border border-[#ECEFF7]` (bỏ hoàn toàn các biến thể cũ `28px` / `32px` / `40px`).
- **Vùng an toàn (Safe Areas):**
  - **Top Safe Area:** `54px` (`h-[54px]` / `pt-[54px]`) — kể cả trên các màn hình có backdrop dim của Bottom Sheet (`02-13`, `05-08`, `06-09`, `06-14`, `06-16`). Không đặt nút tương tác hoặc chữ quan trọng vào vùng này.
  - **Bottom Safe Area:** `34px` (`h-[34px]` / `pb-[34px]`) — bắt buộc hiện diện trên toàn bộ 76 màn hình (bao gồm các màn hình có Bottom Nav, sticky action bar hoặc Modal tiến trình).
- **Chế độ Figma `?embed=1`:** Mọi màn hình HTML hỗ trợ tham số `?embed=1` giúp loại bỏ nền padding ngoài và giữ khung sạch đúng `390 × 844 px` để chụp màn hình hoặc import trực tiếp qua plugin **Figma `html.to.design`**.
- **Lề ngang & Vùng chạm:**
  - Lề màn hình chính: `16px` (`px-4`); khoảng cách cột lưới sách: `12px` (`gap-3`).
  - Vùng chạm tối thiểu (**Touch Target**): **`44 × 44 px`** (`w-11 h-11` / `min-h-[44px]`).
- **Hệ thống Bo góc (Border Radius):**
  - Viewport Frame: `36px` (`rounded-[36px]`)
  - Modal Bottom Sheet (góc trên): `24px` (`rounded-t-[24px]`)
  - Empty / Hero Squircle: `22px` (`rounded-[22px]`)
  - Content Card chính & nút nổi `+`: `16px` (`rounded-[16px]`)
  - CTA Button & Banner Anti-Scam: `14px` (`rounded-[14px]`, cao `44px–48px`)
  - Input & Ảnh bìa sách nhỏ: `12px` (`rounded-[12px]`)
  - Emblem Squircle Header: `10px` (`rounded-[10px]`, `36 × 36 px`)
  - Pill Badge / Filter Chip / Back Button: `9999px` (`rounded-full`)

---

## 6. Thành phần Điều hướng Chuẩn hóa (Standardized Navigation)

### 6.1. Canonical Back Button (Nút Quay lại chuẩn — `43/43` màn hình có nút Back)
Mọi màn hình con có nút quay lại (`36` màn hình nền tảng + `7` màn hình mở rộng `02-12`, `04-07`, `05-11`, `06-13`, `06-15`, `08-05`, `08-06`; tổng `43` màn hình) đều dùng chung 1 đặc tả duy nhất:
- **Kích thước:** `44 × 44 px` (`w-11 h-11`) — đạt chuẩn Touch Target tối thiểu (loại bỏ các bản cũ `36px`/`40px`).
- **Hình dáng & Màu sắc:** `rounded-full bg-white border border-[#ECEFF7] shadow-xs flex items-center justify-center text-[#1E2438]`.
- **Icon:** Material Symbols Outlined **`arrow_back`** kích thước `20px` (`text-[20px]`) — loại bỏ hoàn toàn `arrow_back_ios_new`.

```html
<button class="w-11 h-11 rounded-full bg-white border border-[#ECEFF7] shadow-xs flex items-center justify-center text-[#1E2438] active:scale-95 transition">
  <span class="material-symbols-outlined text-[20px]">arrow_back</span>
</button>
```

### 6.2. Canonical 5-Tab Bottom Navigation Bar (14/14 màn hình Tab chính)
- **Vị trí & Kích thước:** Chiều cao `64px`, đặt ngay phía trên vùng **Bottom Safe Area `34px`** (tổng chiếm `98px` từ mép đáy viewport).
- **Bề mặt:** `rgba(255, 255, 255, 0.94)` (`bg-white/[0.94]`) kết hợp `backdrop-blur-md` (`backdrop-filter: blur(16px)`), viền trên `1px solid #ECEFF7`, bóng `0 -4px 20px rgba(30, 36, 56, 0.06)`.
- **Màu trạng thái:** Tab đang chọn dùng `#596CAD` (`--brand-primary`); tab chưa chọn dùng `#6E768F` (`--text-muted`).

| Vị trí | Nhãn hiển thị | Icon chuẩn (`Material Symbols`) | Quy cách đặc biệt |
| :---: | :--- | :--- | :--- |
| **1** | **Khám phá** | `explore` (`24px`) | Trạng thái active tô màu `#596CAD`, nhãn `11px` SemiBold |
| **2** | **Gợi ý kỳ tới** | `auto_awesome` (`24px`) | Thống nhất thay cho `school` / `recommend` trước đây |
| **3** | **Đăng sách** | `add` (`24px`, màu `#FFFFFF`) | Nút nổi trung tâm `48 × 48 px` (`w-12 h-12 rounded-[16px] -mt-4 bg-[#596CAD] shadow-[0_6px_16px_rgba(89,108,173,0.32)]`) |
| **4** | **Tin nhắn** | `chat_bubble` (active) / `chat_bubble_outline` (inactive) | Thống nhất thay cho `forum` / `chat`; hỗ trợ badge số chưa đọc `#E8A990` / `#596CAD` |
| **5** | **Cá nhân** | `person` (`24px`) | Thống nhất thay cho `account_circle` |

*(Ẩn Bottom Navigation Bar trên các màn hình Splash/Onboarding/Auth, luồng Đăng sách 2 bước, Chi tiết sách, Khung chat chi tiết và các màn hình con đẩy từ Hồ sơ.)*

---

## 7. Chính sách Tài nguyên Ngoại tuyến (Offline-First Asset Policy)

Để toàn bộ **76 màn hình** (152 file HTML Light & Dark) hiển thị nhất quán **100% khi không có mạng** và **không bao giờ gặp lỗi ảnh chết** khi import vào Figma:
1. **Logo thương hiệu:** Luôn tải từ file vector nội bộ `../../../brand/unibook-logo.svg`.
2. **Ảnh bìa giáo trình (Pastel CSS/HTML Book Cover Cards):**
   - **0 URL ảnh ngoài** (đã loại bỏ hoàn toàn 8 liên kết `lh3.googleusercontent.com/aida-public/...` ở `03-08`, `04-05`, `04-06`).
   - Toàn bộ ảnh bìa sách được dựng bằng thẻ bìa giáo trình pastel HTML/CSS cục bộ đồng bộ phong cách với `03-01`, `03-03`, `04-01`: bo góc `12px`, viền hairline `1px solid #ECEFF7`, nền pastel nhẹ theo nhóm môn (`#E8ECF7`, `#E3F1E8`, `#F7E3D8`, `#FBF5E8`), hiển thị mã môn học + tiêu đề rút gọn + gáy sách tối giản.
   - Trạng thái **Đã bán** hoặc **Cần kết nối mạng (Offline)** giữ nguyên hiệu ứng làm mờ `opacity-60` / `opacity-50` kèm badge trạng thái rõ ràng.

---

## 8. Thành phần UI Cốt lõi (Core Components)

- **Buttons:**
  - *Primary:* Cao `48px`, `rounded-[14px]`, nền `#596CAD`, chữ `#FFFFFF` (`button-primary`). Nhấn: `#485994` + `scale(0.98)`.
  - *Secondary:* Cao `48px`, `rounded-[14px]`, nền `#E8ECF7`, chữ `#1E2438`.
  - *Outline:* Cao `48px`, `rounded-[14px]`, nền `#FFFFFF`, viền `1.5px solid #D8DEEE`, chữ `#1E2438`.
  - *Destructive / Report:* Cao `44px`, `rounded-[14px]`, nền `#FDE8E8`, viền `1px solid #B42318`, chữ `#912018`.
- **Input Fields & Search Bars:** Cao `48px`, `rounded-[12px]`, nền `#FFFFFF`, viền `1px solid #D8DEEE`, padding ngang `14px`. Focus: `1.5px solid #596CAD` + ring `0 0 0 3px rgba(89, 108, 173, 0.15)`.
- **Filter Chips:** Cao `36px`, `rounded-full`, padding `0 14px`. Chưa chọn: `#FFFFFF` + viền `#D8DEEE` + chữ `#5A627A`. Đã chọn: `#E8ECF7` + viền `#596CAD` + chữ `#596CAD`.
- **Anti-Scam Alert Banner (Level 3):** Nền `#FDE8E8`, viền `1.5px solid #B42318`, `rounded-[14px]`, padding `12px 14px`, bóng `0 8px 24px rgba(30, 36, 56, 0.10)`, icon cảnh báo `20 × 20 px` màu `#B42318`, tiêu đề `#912018`, nội dung giải thích `#1E2438`.

---

## 9. Ma trận Trạng thái Thành phần (Component States Matrix)

Toàn bộ 76 màn hình phủ đủ **9 trạng thái UX chuẩn hóa**:

| Trạng thái (`State`) | Badge màu | Quy chuẩn hiển thị & Tương tác | Màn hình tiêu biểu |
| :--- | :--- | :--- | :--- |
| **`Core`** | `#E8ECF7` / `#596CAD` | Luồng chính đầy đủ dữ liệu thật, tuân thủ `tabular-nums` & `line-clamp-2`. | `01-01`, `03-01`, `04-01`, `05-11`, `06-13`, `06-14`, `08-05` |
| **`Modal`** | `#EBEDFF` / `#36466B` | Bottom Sheet `rounded-t-[24px]` hoặc trình soi toàn màn, nền scrim `bg-[#1E2438]/30..60`, giữ nguyên Safe Area `54px`/`34px`. | `02-06`, `02-13`, `03-02`, `04-02`, `05-08`, `05-09`, `06-04`, `06-09`, `06-16` |
| **`Success`** | `#E3F1E8` / `#194D33` | Xác nhận hoàn tất bằng cặp màu Mint (`#E3F1E8`/`#194D33`), kèm CTA đi tiếp luồng tiếp theo. | `02-04`, `05-03`, `07-05` |
| **`Loading`** | `#F0F3FA` / `#485994` | Tiến trình đang xử lý (duyệt thẻ 24h, nén/tải ảnh WebP) với thanh tiến trình `#596CAD` & `%` `tabular-nums`. | `02-10`, `05-05` |
| **`Skeleton (CLS=0)`** | `#F0F3FA` / `#5A627A` | Khung xương shimmer tỷ lệ 1:1 khớp tuyệt đối kích thước thẻ thật & giữ nguyên Bottom Nav, đảm bảo **CLS = 0**. | `03-05`, `04-04`, `06-06`, `07-08` |
| **`Empty`** | `#FBF5E8` / `#4A3B18` | Minh họa squircle `22px` nền pastel nhẹ, thông điệp khích lệ & 1 CTA chính rõ ràng. | `03-04`, `03-06`, `03-07`, `06-07`, `07-09`, `08-06` |
| **`Error`** | `#FDE8E8` / `#912018` | Báo lỗi inline, sách đã bán/`404`, lỗi tải từng phần hoặc lockout OTP: giọng văn bình tĩnh, luôn cung cấp lối thoát / gợi ý thay thế. | `02-05`, `02-09`, `02-11`, `02-12`, `04-05`, `04-07`, `05-04` |
| **`Safety (Level 3)`** | `#FDE8E8` / `#912018` | Cảnh báo chống lừa đảo STK/QR, phản ánh sai lệch, từ chối hoàn trả COD & chặn tài khoản ở Elevation Level 3 (`#B42318`). | `06-03`, `06-12`, `06-15`, `07-04`, `08-03` |
| **`Offline Cache`** | `#F7E3D8` / `#5C2B1B` | Bảo toàn bản nháp cục bộ / hàng đợi gửi tin / xem cache read-only; mục cần mạng làm mờ `opacity-50..60` + nút Thử lại. | `02-07`, `03-08`, `04-06`, `05-06`, `06-08`, `07-10` |

---

## 10. Nhật ký Đồng bộ UI v2.0 (v2.0 Synchronization Changelog)

Bảng tổng hợp 8 nhóm chuẩn hóa đã áp dụng xuyên suốt trên toàn bộ **66 màn hình nền tảng** từ bản xuất Stitch ban đầu lên chuẩn **UniBook Design System v2.0** (và tiếp tục được tuân thủ 100% trên **10 màn hình mở rộng Anti-Stuck & Rollback** bổ sung ngày 2026-11-23, nâng tổng lên **76 màn hình / 152 file HTML**):

| # | Hạng mục kiểm toán | Trạng thái trước (v1.x Stitch Export) | Chuẩn hóa sau đồng bộ (**v2.0 Unified**) | Phạm vi tác động |
| :---: | :--- | :--- | :--- | :--- |
| **1** | **Khung Viewport & Bo góc** | 4 kiểu bo góc lệch nhau (`28px`, `32px`, `36px`, `40px`) và viền không đều. | Thống nhất 100% khung `390 × 844 px`, `rounded-[36px]`, viền hairline `border-[#ECEFF7]`. | `66 / 66` màn hình |
| **2** | **Color Tokens & Zero `#000`** | 50 màn hình dùng M3 `#405393` / `#151b2e`; 2 màn dùng `bg-black/...`. | Đồng bộ về `--brand-primary: #596CAD`, `--text-primary: #1E2438`; thay toàn bộ `bg-black/...` bằng `bg-[#1E2438]/...` (`0` `#000000`). | `52` màn hình |
| **3** | **Logo Thương hiệu** | `02-01` và `03-01/05..08` dùng inline `<svg>` cũ không khớp nhận diện. | Thay thế 100% bằng `../../../brand/unibook-logo.svg` chuẩn squircle đám mây + sách mở. | `6` màn hình |
| **4** | **Bottom Navigation Bar** | Lệch icon (`school`, `recommend`, `forum`, `chat`, `account_circle`), lệch màu nút `+`, thiếu Safe Area đáy & blur. | Chuẩn hóa 5 icon (`explore`, `auto_awesome`, `add` `#596CAD` nổi `48×48px`, `chat_bubble`/`chat_bubble_outline`, `person`), cao `64px` trên Safe Area `34px`, `rgba(255,255,255,0.94)` + `backdrop-blur-md`. | `14 / 14` màn Tab |
| **5** | **Safe Area (`54px` / `34px`)** | Thiếu Safe Area trên ở 2 màn (`05-08`, `06-09`) và Safe Area đáy ở 6 màn (`03-05..08`, `05-05`, `07-01`). | Bổ sung đầy đủ Top Safe Area `54px` và Bottom Safe Area `34px` trên toàn hệ thống. | `8` màn hình |
| **6** | **Canonical Back Button** | Lẫn `arrow_back_ios_new`, vùng chạm `< 44px` (`36px`/`40px`), và kiểu nút vuông `bg-black/5`. | Đồng bộ nút tròn trắng `44 × 44 px` (`w-11 h-11 rounded-full bg-white border-[#ECEFF7]`) + icon `arrow_back` `20px`. | `30 / 30` màn có Back |
| **7** | **Numeric `tabular-nums`** | 34 màn hình hiển thị giá, `%`, sao, bộ đếm nhưng thiếu `tabular-nums`. | Bổ sung utility & gắn `tabular-nums` cho toàn bộ dữ liệu số. | `34` màn hình |
| **8** | **Offline-First Covers** | 8 URL ảnh ngoài `lh3.googleusercontent.com` ở `03-08`, `04-05`, `04-06`. | Thay thế bằng thẻ bìa sách pastel CSS/HTML nội bộ — **100% Offline Ready**, `0` link ảnh ngoài. | `3` màn hình (8 ảnh) |

---

## 11. Chế độ Tối — Dark Mode (**Midnight Academic Ink & Slate**)

> Hệ thống **Dark Mode** mở rộng toàn bộ **76 màn hình** (`*-dark.html`) với **100% layout parity** (giữ nguyên cấu trúc DOM, khung `390 × 844 px`, `rounded-[36px]`, Safe Area `54px`/`34px`, `Plus Jakarta Sans`, `tabular-nums`, `line-clamp-2`, `?embed=1`, và toàn bộ nội dung tiếng Việt). Tuyệt đối **không dùng `#000000`** (`#000`, `bg-black`, `text-black`).

### 11.1. Bảng màu Dark Mode (Midnight Academic Ink & Slate)

| Token | Light Mode | Dark Mode | Vai trò sử dụng |
| :--- | :--- | :--- | :--- |
| Standalone Bg (`body.unibook-standalone`) | `#EBF0F8` | `#090C14` | Nền trang bọc ngoài khi xem file đơn lẻ |
| `--bg-canvas` (Level 0) | `#F7F8FC` | `#0E121E` | Nền màn hình chính (**Midnight Slate**) |
| `--surface-card` (Level 1) | `#FFFFFF` | `#151B2C` | Nền thẻ nội dung, bottom sheet, input, card sách |
| `--surface-subtle` (Level 1.5) | `#F0F3FA` | `#1C2338` | Nền thanh segment, ô tìm kiếm phụ, badge trung tính |
| Sticky Glass (Level 2) | `rgba(255, 255, 255, 0.94)` | `rgba(21, 27, 44, 0.92)` | Sticky Header & Bottom Nav (`backdrop-filter: blur(16px)`) |
| `--brand-cta` (Solid Buttons & FAB `+`) | `#596CAD` (`#485994` pressed) | `#596CAD` (`#485994` pressed) | Nút CTA chính đặc & nút `+` nổi trung tâm với chữ/icon `#FFFFFF` |
| `--brand-primary` (Accent / Links / Focus) | `#596CAD` (`#485994` pressed) | `#7B8FD1` (`#6579BD` pressed) | Liên kết, tab active, icon nhấn mạnh, viền focus trên nền tối |
| `--brand-primary-soft` | `#E8ECF7` | `#202945` | Nền chip đã chọn, nút phụ, tag mã môn học |
| `--text-primary` | `#1E2438` | `#EDF0F7` | Chữ chính, tiêu đề, giá tiền, icon chính |
| `--text-secondary` | `#5A627A` | `#A6B0C9` | Phụ đề, mô tả, metadata |
| `--text-muted` | `#6E768F` | `#7C86A3` | Placeholder, timestamp, nhãn tab chưa chọn |
| `--border-subtle` | `#ECEFF7` | `#232B42` | Viền hairline `1px` quanh viewport, card và Bottom Nav |
| `--border-default` | `#D8DEEE` | `#2F3A57` | Viền input, nút outline, thanh phân cách nhấn |
| `--overlay-light` | `rgba(30, 36, 56, 0.05)` – `0.10` | `rgba(237, 240, 247, 0.06)` – `0.12` | Hiệu ứng hover/active tinh tế |
| `--overlay-scrim` | `rgba(30, 36, 56, 0.30)` – `0.60` | `rgba(7, 9, 16, 0.72)` | Lớp nền tối mờ phía sau Bottom Sheet / Modal |

### 11.2. Semantic Pairs (Dark Mode)

| Nhóm ngữ nghĩa | Nền (Background) | Chữ (Text) | Icon / Viền nhấn | Ngữ cảnh sử dụng |
| :--- | :--- | :--- | :--- | :--- |
| **Mint (Xác minh & An toàn)** | `#162B24` | `#8ED4B0` | `#2A5947` | Huy hiệu Đã xác minh SV, hoàn tất giao dịch, trạng thái an toàn |
| **Peach (Quà kèm & Đổi sách)** | `#2E201B` | `#F2B69D` | `#5E3C30` | Đồ tặng kèm, Đã đổi sách, badge chưa đọc, trạng thái offline cache |
| **Sand (Highlight & Nháp)** | `#2B2517` | `#EDD59B` | `#594A2A` | Trang đã highlight, ghi chú sách, bản nháp ngoại tuyến, empty accent |
| **Alert (Level 3 Anti-Scam)** | `#331719` | `#FCA5A5` | `#D94A4A` | Lá chắn Anti-Scam, báo cáo vi phạm, lỗi xác thực, nút hủy/xóa |

### 11.3. Quy chuẩn Thành phần, Logo & Tài nguyên Dark Mode
- **Logo Dark (`../../../brand/unibook-logo-dark.svg`):** Đồng bộ hình học 1:1 với `unibook-logo.svg`, sử dụng `#app-icon-bg` (`#1C2338` / viền `#2F3A57`), `#cloud` (`#202945` / viền `#7B8FD1`), `#book-fill` (`#151B2C`), `#book-outline` & `#book-spine` (`#7B8FD1`), `#book-pages-accent` & `#bookmark-ribbon` (`#E8A990`).
- **Elevation Dark Mode:**
  - *Level 0 (Canvas Base):* `#0E121E` (trên Splash/Onboarding dùng radial glow rất nhẹ `rgba(123, 143, 209, 0.14)` và `rgba(232, 169, 144, 0.09)`).
  - *Level 1 (Cards):* `#151B2C`, viền `1px solid #232B42`, bóng `0 4px 16px rgba(5, 7, 14, 0.35)`.
  - *Level 2 (Sticky Headers & Bottom Nav):* `rgba(21, 27, 44, 0.92)` + `backdrop-filter: blur(16px)`, viền `#232B42`, bóng ngược `0 -4px 20px rgba(5, 7, 14, 0.45)`.
  - *Level 3 (Anti-Scam & Floating CTA):* Cảnh báo nền `#331719`, viền `1.5px solid #D94A4A`, chữ `#FCA5A5`; nút nổi `+` giữ `#596CAD` với bóng `0 6px 16px rgba(89, 108, 173, 0.35)`.
- **Canonical Back Button & Bottom Nav:** Back Button dùng `bg-[#151B2C] border-[#232B42] text-[#EDF0F7]`; Bottom Nav dùng tab active `#7B8FD1`, inactive `#7C86A3`, nút `+` giữ `bg-[#596CAD] text-white`.
- **Offline-First Book Covers (Dark):** Đổi sang các mặt bìa tối (`#1E2740`, `#192D26`, `#2F221D`, `#2C2618`, `#151B2C`) kèm viền `#2F3A57` và chữ `#EDF0F7` / `#A6B0C9`.
- **Trình soi Highlight (`04-book-detail-transparency/02-highlight-page-inspector-dark.html`):** Giữ nguyên vùng soi ảnh chống chói `#1E2438`, cập nhật outer standalone `#090C14`, viền `#232B42` và drawer/panel `#151B2C`.
- **Quy ước file & Thư viện xem trước (`index.html`):** Mỗi màn hình có 1 file Light (`*.html`) và 1 file Dark (`*-dark.html`) đặt song song tại `screens/light/01-..08-` và `screens/dark/01-..08-` (logo trong `brand/`, tài liệu trong `docs/`) (tổng `76 Light + 76 Dark = 152` file HTML). `index.html` cung cấp bộ chuyển **Sáng / Tối / So sánh (2-up)** trực tiếp trên thanh header cố định.

---

## 12. Bộ SVG Icon Chuẩn hóa (**Apple HIG × UniBook SVG System**)

- **Đường dẫn:** [`assets/icons/`](../icons/index.html) (`138` UI icons trong `icons/svg/`, `6` semantic icons trong `icons/semantic/` — tổng **`144` SVG icons** trích xuất đầy đủ từ `76/76` màn hình Light, kèm `icons/manifest.json` và gallery `icons/index.html`).
- **Quy cách:** Lưới `24 × 24 px` (`2px` safe padding theo Apple HIG), nét `1.75px` bo tròn (`round` cap/join), màu mặc định `color="#1E2438"` (Deep Navy Ink, không dùng `#000000`), cấu trúc 3 lớp (`#shadow` dịch `dy="0.85"` `#0E121E` `12%`, `#tint` `14%`, `#icon`) tương thích hoàn toàn với `flutter_svg` trên iOS/Android, Web và Figma.
