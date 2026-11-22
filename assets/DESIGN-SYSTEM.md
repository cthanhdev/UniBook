# UniBook Design System — Academic Cloud & Ink

> Tiêu chuẩn giao diện đồng bộ trực tiếp từ Stitch Project `13414493714440656526` (**UniBook Mobile Design System**), áp dụng cho ứng dụng di động **UniBook Campus Exchange** (iOS Portrait **390 × 844 px**).

---

## 1. Logo Thương hiệu (Brand Assets)
- **Vector gốc chuẩn App Icon (`1024 × 1024 px`):** [`unibook-logo.svg`](./unibook-logo.svg) — Squircle chuẩn iOS nền `#E8ECF7`, viền hairline `#D8DEEE`, tách 2 layer `#app-icon-bg` và `#emblem`.
- **PNG xuất kiểm tra (`1024 × 1024 px` RGBA):** [`unibook-logo.png`](./unibook-logo.png).
- Các màn hình Launch & Onboarding sử dụng trực tiếp `../unibook-logo.svg` để đảm bảo sắc nét ở mọi độ phân giải và hiển thị ngoại tuyến.

---

## 2. Nguyên tắc thiết kế cốt lõi (Design Principles)
- **Pastel Surfaces, High-Contrast Inks:** Tuyệt đối **không dùng đen thuần `#000000`**. Toàn bộ chữ chính và icon đường nét dùng **Deep Navy Ink (`#1E2438` / `#151b2e`)** trên các bề mặt pastel nhẹ để đạt chuẩn tương phản WCAG AA/AAA.
- **Academic Precision:** Mọi giá tiền, mã số sinh viên (MSSV), đếm ngược OTP, số trang, điểm đánh giá bắt buộc dùng `font-variant-numeric: tabular-nums`. Tên sách giới hạn tối đa 2 dòng (`line-clamp-2`).
- **Campus Safety First:** Cảnh báo chống lừa đảo chuyển khoản (Anti-Scam Guardrail) dùng nền hồng cảnh báo `#FDE8E8`, viền `1.5px solid #B42318`, chữ `#912018` nổi bật ở Elevation Level 3.
- **No Fake System Chrome:** Không vẽ thanh trạng thái hệ điều hành (giờ, pin, Wi-Fi), tai thỏ/Dynamic Island hay home indicator cứng bên trong giao diện; chừa vùng an toàn trên `54px` và đáy `34px`.

---

## 3. Bảng màu chuẩn (Color Tokens)

| Token | Hex | Vai trò sử dụng |
| :--- | :--- | :--- |
| `--bg-canvas` | `#F7F8FC` | Nền màn hình chính (Cloud Mist) |
| `--surface-card` | `#FFFFFF` | Nền thẻ nội dung, bottom sheet, card sách |
| `--surface-subtle` | `#F0F3FA` | Nền thanh segment, ô tìm kiếm phụ, badge trung tính |
| `--brand-primary` | `#596CAD` | Nút CTA chính, tab đang chọn, icon nhấn mạnh, viền focus |
| `--brand-primary-pressed` | `#485994` | Trạng thái nhấn của nút chính |
| `--brand-primary-soft` | `#E8ECF7` | Nền chip đã chọn, nút phụ, tag mã môn học, nền Logo Squircle |
| `--primary` (M3 alias) | `#405393` | Nền nhấn đậm trong một số component Stitch |
| `--text-primary` / `--on-surface` | `#1E2438` / `#151b2e` | Chữ chính, tiêu đề, giá tiền, icon chính |
| `--text-secondary` | `#5A627A` | Phụ đề, mô tả, metadata |
| `--text-muted` | `#6E768F` | Placeholder, timestamp, nhãn phụ ít ưu tiên |
| `--border-default` | `#D8DEEE` | Viền input, nút outline, khung ngoài viewport |
| `--border-subtle` | `#ECEFF7` | Viền hairline `1px` quanh card trắng |
| `--accent-mint-soft` / `--badge-mint-text` | `#E3F1E8` / `#194D33` (icon `#B9D9C5`) | Huy hiệu **Đã xác minh SV**, hoàn tất, trạng thái an toàn |
| `--accent-peach-soft` / `--badge-peach-text` | `#F7E3D8` / `#5C2B1B` (icon `#E8A990`) | **Đồ tặng kèm**, trạng thái **Đã đổi sách**, đang đối chiếu |
| `--accent-sand-soft` / `--badge-sand-text` | `#FBF5E8` / `#4A3B18` (icon `#E7D3AA`) | **Trang đã highlight**, ghi chú sách, bản nháp ngoại tuyến |
| `--alert-bg` / `--alert-border` / `--alert-text` | `#FDE8E8` / `#B42318` / `#912018` | Cảnh báo Anti-Scam, báo cáo vi phạm, lỗi xác thực |

---

## 4. Typography (**Plus Jakarta Sans**)

| Role | Size / Line-Height | Weight | Letter Spacing | Ghi chú |
| :--- | :--- | :---: | :--- | :--- |
| `display-hero` | `24px / 32px` | 700 (Bold) | `-0.02em` | Màn hình Welcome / Hero |
| `screen-title` | `20px / 28px` | 700 (Bold) | `-0.015em` | Tiêu đề chính mỗi màn (tối đa 1/màn) |
| `section-header` | `16px / 22px` | 600 (SemiBold) | `-0.01em` | Tiêu đề nhóm mục, bottom sheet |
| `button-primary` | `15px / 20px` | 600 (SemiBold) | `0` | Nhãn CTA chính |
| `price-exchange` | `15px / 20px` | 700 (Bold) | `-0.01em` | Bắt buộc `tabular-nums` |
| `card-title` | `14px / 20px` | 600 (SemiBold) | `0` | Tên giáo trình (tối đa 2 dòng) |
| `body-regular` | `14px / 20px` | 400 (Regular) | `0` | Nội dung mô tả, chat bubble |
| `button-destructive` | `14px / 20px` | 600 (SemiBold) | `0` | Nút báo cáo / hủy hành động |
| `badge-metadata` | `12px / 16px` | 600 (SemiBold) | `0` | Pill badges, filter chips |
| `caption-timestamp` | `11px / 14px` | 500 (Medium) | `0.01em` | Giờ gửi tin, nhãn bottom tab |

---

## 5. Layout, Safe Area & Bo góc
- **Viewport chuẩn:** `390 × 844 px`
- **Safe Area:** Đỉnh `54px` trống (chỉ chứa ambient pastel glow nếu có), Đáy `34px` trống cho home indicator.
- **Lề ngang:** `16px` cho màn hình chính, `12px` giữa các cột thẻ lưới.
- **Touch Target:** Tối thiểu `44 × 44 px`.
- **Border Radius:**
  - Pill / Badge / Filter Chip: `9999px`
  - Empty / Hero Squircle: `22px`
  - Modal Bottom Sheet (góc trên): `24px`
  - Card nội dung chính: `16px`
  - Nút CTA & Banner Anti-Scam: `14px` (chiều cao `44px–48px`)
  - Input & Ảnh bìa sách nhỏ: `12px`
  - Emblem Squircle thanh điều hướng: `10px` (`36 × 36 px`)

---

## 6. Bottom Navigation Bar thống nhất (5 mục)
Chiều cao `64px` nằm ngay trên Safe Area đáy `34px`, nền `rgba(255, 255, 255, 0.94)` + `backdrop-filter: blur(16px)`, viền trên `1px solid #ECEFF7`, bóng `0 -4px 20px rgba(30, 36, 56, 0.06)`:
1. **Khám phá** — icon `explore`
2. **Gợi ý kỳ tới** — icon `auto_awesome`
3. **Đăng sách** (nút trung tâm nổi lên `8px`) — squircle `48 × 48 px` nền `#596CAD`, icon trắng + nhãn `Đăng sách` bên dưới
4. **Tin nhắn** — icon `chat_bubble_outline` / `chat_bubble` (+ badge số chưa đọc)
5. **Cá nhân** — icon `person`

*(Ẩn Bottom Navigation trên các màn hình Splash/Onboarding/Auth, Đăng sách 2 bước, Chi tiết sách, Khung chat chi tiết và các màn hình con đẩy từ Hồ sơ.)*

---

## 7. Tài liệu gốc từ Google Stitch (`designMd`)

```yaml
---
name: Academic Cloud & Ink
colors:
  surface: '#faf8ff'
  surface-dim: '#d4d9f4'
  surface-bright: '#faf8ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f3ff'
  surface-container: '#ebedff'
  surface-container-high: '#e3e7ff'
  surface-container-highest: '#dce1fd'
  on-surface: '#151b2e'
  on-surface-variant: '#454650'
  inverse-surface: '#2a3044'
  inverse-on-surface: '#eff0ff'
  outline: '#757681'
  outline-variant: '#c5c6d2'
  surface-tint: '#485b9b'
  primary: '#405393'
  on-primary: '#ffffff'
  primary-container: '#596cad'
  on-primary-container: '#f2f2ff'
  inverse-primary: '#b5c4ff'
  secondary: '#4e5e84'
  on-secondary: '#ffffff'
  secondary-container: '#c1d1fd'
  on-secondary-container: '#49597f'
  tertiary: '#7b4b36'
  on-tertiary: '#ffffff'
  tertiary-container: '#97624d'
  on-tertiary-container: '#fff0ec'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dce1ff'
  primary-fixed-dim: '#b5c4ff'
  on-primary-fixed: '#00164e'
  on-primary-fixed-variant: '#2f4381'
  secondary-fixed: '#d9e2ff'
  secondary-fixed-dim: '#b6c6f1'
  on-secondary-fixed: '#071a3d'
  on-secondary-fixed-variant: '#36466b'
  tertiary-fixed: '#ffdbce'
  tertiary-fixed-dim: '#f9b89e'
  on-tertiary-fixed: '#331103'
  on-tertiary-fixed-variant: '#683b28'
  background: '#faf8ff'
  on-background: '#151b2e'
  surface-variant: '#dce1fd'
  bg-canvas: '#F7F8FC'
  surface-card: '#FFFFFF'
  surface-subtle: '#F0F3FA'
  brand-primary-pressed: '#485994'
  brand-primary-soft: '#E8ECF7'
  accent-peach-soft: '#F7E3D8'
  accent-mint: '#B9D9C5'
  accent-mint-soft: '#E3F1E8'
  accent-sand: '#E7D3AA'
  accent-sand-soft: '#FBF5E8'
  text-secondary: '#5A627A'
  text-muted: '#6E768F'
  border-default: '#D8DEEE'
  border-subtle: '#ECEFF7'
  alert-bg: '#FDE8E8'
  alert-border: '#B42318'
  alert-text: '#912018'
  badge-peach-text: '#5C2B1B'
  badge-mint-text: '#194D33'
  badge-sand-text: '#4A3B18'
typography:
  display-hero:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.02em
  screen-title:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '700'
    lineHeight: 28px
    letterSpacing: -0.015em
  section-header:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 22px
    letterSpacing: -0.01em
  button-primary:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: '0'
  price-exchange:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '700'
    lineHeight: 20px
    letterSpacing: -0.01em
  card-title:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: '0'
  body-regular:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
    letterSpacing: '0'
  button-destructive:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: '0'
  badge-metadata:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: '0'
  caption-timestamp:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.01em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 16px
  gutter-sm: 12px
  margin: 16px
  margin-safe-top: 54px
  margin-safe-bottom: 34px
  space-xs: 4px
  space-sm: 8px
  space-md: 12px
  space-lg: 16px
  space-xl: 20px
  space-2xl: 24px
---

## Brand & Style

This design system blends academic utility with gentle, modern warmth—synthesizing airy pastel surfaces with structured, high-legibility typographic cards. Designed primarily for university students navigating campus textbook exchanges and peer-to-peer resource sharing, the visual personality emphasizes trust, scholarly calm, and transparent communication.

### Design Principles
- **Pastel Surfaces, High-Contrast Inks:** True black (`#000000`) is strictly avoided across all interfaces. In its place, Deep Navy Ink anchors text hierarchy, while tinted pastels are relegated to containers, category surfaces, and non-text visual accents to guarantee strict WCAG AA/AAA legibility.
- **Academic Precision:** Quantitative data—including textbook wear states, highlighted margins, course codes, and pricing—demands tabular alignment and unambiguous visual distinction.
- **Campus Safety First:** Prominent visual safeguards (such as real-time anti-scam warnings and verified student credentials) establish an environment of shared peer accountability and safe physical handovers.
- **Airy Tactility:** Soft squircle silhouettes, subtle ink-tinted shadows, and delicate interior boundary lines evoke clean paper and structured notebooks without skeuomorphic clutter.

## Colors

The color architecture enforces a dedicated single light-mode canvas. Soft pastel hues provide immediate contextual grounding for condition badges and illustrations, while high-contrast ink values carry all essential data and typography.

### Palette Architecture
- **Primary (`#596CAD`):** Periwinkle Blue drives core interactive elements, active tab states, major calls to action, and primary brand outlines. When pressed, it shifts to `--brand-primary-pressed` (`#485994`).
- **Canvas & Surface:** Grounded in Cloud Mist (`#F7F8FC`), elevated cards rest on Pure White (`#FFFFFF`) with subtle hairlines (`#ECEFF7`), while segmented filters and secondary backgrounds utilize `#F0F3FA`.
- **Text & Contrast:** Primary copy, headings, and monetary tags utilize Deep Navy Ink (`#1E2438`). Metadata and secondary attributes use Slate Navy (`#5A627A`), while placeholders and de-emphasized notations rely on `--text-muted` (`#6E768F`).
- **Semantic Domain Pairings:** To enforce WCAG AA/AAA compliance on pastels:
  - *Verified Student:* `--accent-mint-soft` (`#E3F1E8`) background paired strictly with `#194D33` text and `#B9D9C5` icons.
  - *Bonus / Freebie:* `--accent-peach-soft` (`#F7E3D8`) background paired strictly with `#5C2B1B` text and `#E8A990` icons.
  - *Highlight Condition:* `--accent-sand-soft` (`#FBF5E8`) background paired strictly with `#4A3B18` text and `#E7D3AA` icons.
- **Safety & Verification:** High-risk notifications and destructive campus scam alerts utilize high-saturation crimson strokes (`#B42318`) over soft alert rose (`#FDE8E8`) with deep crimson copy (`#912018`).

## Typography

The typography scale relies on `Plus Jakarta Sans` across all roles, balancing geometric clarity with humanist terminal curves.

### Numerical Alignment & Tabular Data
All currency tags, price amounts, page counts, exchange ratios, and countdown counters must explicitly declare `font-variant-numeric: tabular-nums`. This prevents layout shifts when prices recalculate and guarantees crisp vertical alignment in lists and transaction breakdowns.

### Truncation & Hierarchy Constraints
- **Book Titles:** Card and listing titles are strictly clamped to a maximum of 2 lines (`line-clamp-2`), preserving uniform vertical rhythm across multi-column grids.
- **Section Headers:** H2 headings (`16px/22px`) maintain a tight negative letter spacing (`-0.01em`) to create a firm anchor for listing carousels and filter stacks.
- **Metadata Badges:** Rendered at `12px` SemiBold to preserve clear legibility even inside tinted pill containers.

## Layout & Spacing

Layout geometry is optimized around standard mobile screen widths (`390 × 844 pt`) with strict observance of device safe zones and physical ergonomics.

### Device Margins & Safe Areas
- **Top Safe Area:** The uppermost `54px` is reserved for system status fixtures and ambient canvas gradients. No interactive triggers or critical copy may encroach on this zone.
- **Bottom Safe Area:** The bottom `34px` accommodates the system home indicator. Surface fills and navigation bars extend downward into this area, but interactive tap areas must remain above it.
- **Horizontal Screen Gutter:** Primary screens employ a standard `16px` margin on outer canvas edges, dropping to `12px` for nested horizontal carousels and compact listing grids.

### Vertical Rhythm & Touch Targets
- **Interactive Targets:** Every actionable touch point—buttons, icon triggers, chip dismissals, and text fields—must meet a minimum physical footprint of `44 × 44 pt`.
- **Vertical Hierarchy:** Section groupings are separated by `20px` to `24px`. Internal card content rhythm progresses geometrically from `4px` (icon-to-text) to `8px` (label-to-value) and `12px` (between distinct attribute clusters).

## Elevation & Depth

Visual depth avoids stark black drops and heavy skeuomorphic cast shadows. Instead, the design system utilizes low-opacity, ink-tinted ambient shadows paired with crisp structural boundary strokes.

### Elevation Hierarchy
- **Level 0 (Canvas Base):** Flat `#F7F8FC` surface illuminated by two subtle top-corner radial gradients (`rgba(152, 168, 210, 0.15)` and `rgba(232, 169, 144, 0.12)`) blurred across the upper viewport.
- **Level 1 (Content Cards & Lists):** `#FFFFFF` containers bounded by a `1px solid #ECEFF7` hairline, lifted by `0 4px 16px rgba(30, 36, 56, 0.05)`.
- **Level 2 (Sticky Headers & Navigation):** `rgba(255, 255, 255, 0.94)` background paired with `backdrop-filter: blur(16px)` and anchored by an inverted shadow: `0 -4px 20px rgba(30, 36, 56, 0.06)`.
- **Level 3 (Alerts & Floating CTAs):** Crucial anti-scam warnings and raised floating actions utilize `0 8px 24px rgba(30, 36, 56, 0.10)` to establish immediate foreground prominence.

### Surface Outlines
To prevent cards from visually melting into the light canvas, all elevated containers reinforce their edges with a `1px solid #ECEFF7` or `#D8DEEE` stroke, ensuring clear visual separation under all ambient display conditions.

## Shapes

The geometric architecture balances organic soft-corner squircles with functional UI capsules.

### Radius Assignments
- **Pill Capsule (`9999px`):** Used universally across status indicators, academic condition tags, filter chips, and interactive pill badges.
- **Large Squircle (`22px`):** Reserved for empty state graphic mounts and onboarding hero containers (`80 × 80 px`).
- **Primary Cards (`16px`):** Applied to textbook listing cards, recommendation banners, and modal dialog envelopes.
- **Standard Controls (`14px`):** Applied to primary, secondary, and outline action buttons (`48px` height) and safety alert modules.
- **Inputs & Thumbnails (`12px`):** Applied to search inputs, form text fields, and textbook cover thumbnails.
- **Emblem Squircle (`10px`):** Used for top navigation brand marks and compact user avatars (`36 × 36 px`).

## Components

### Buttons
- **Primary Action:** Height `48px`, border-radius `14px`, background `--brand-primary` (`#596CAD`), typography `button-primary` in `#FFFFFF`. On tap, scales to `0.98` with background shifting to `#485994`. Loading state features a centered `18px` spinner with a 25% opacity track.
- **Secondary Action:** Height `48px`, border-radius `14px`, background `--brand-primary-soft` (`#E8ECF7`), text `--text-primary` (`#1E2438`).
- **Outline Action:** Height `48px`, border-radius `14px`, background `#FFFFFF`, border `1.5px solid #D8DEEE`, text `--text-primary` (`#1E2438`).
- **Destructive / Report Action:** Height `44px`, border-radius `14px`, background `--alert-bg` (`#FDE8E8`), border `1px solid #B42318`, text `--alert-text` (`#912018`), typography `button-destructive`.

### Semantic Status Badges & Chips
Badges use a full capsule radius (`9999px`), internal padding of `6px 10px`, and `12px` SemiBold typography with a `4px` gap before a `14 × 14 px` icon.
- **Verified Student ("Đã xác minh SV"):** Background `--accent-mint-soft` (`#E3F1E8`), border none, icon `--accent-mint` (`#B9D9C5`), text `#194D33`.
- **Bonus / Freebie ("Đồ tặng kèm"):** Background `--accent-peach-soft` (`#F7E3D8`), border none, icon `--accent-peach` (`#E8A990`), text `#5C2B1B`.
- **Highlight Declaration ("Trang đã highlight"):** Background `--accent-sand-soft` (`#FBF5E8`), border none, icon `--accent-sand` (`#E7D3AA`), text `#4A3B18`.
- **Filter Chips:** Height `36px`, border-radius `9999px`, padding `0 14px`. Unselected: `#FFFFFF` fill, `1px solid #D8DEEE`, text `--text-secondary` (`#5A627A`). Selected: `--brand-primary-soft` (`#E8ECF7`) fill, `1px solid #596CAD`, text `--brand-primary` (`#596CAD`).

### Input Fields & Search Bars
- Height `48px`, border-radius `12px`, background `#FFFFFF`, border `1px solid #D8DEEE`, horizontal padding `14px`.
- Text color is `--text-primary` (`#1E2438`), while placeholder copy uses `--text-muted` (`#6E768F`).
- Focused state transitions the border to `1.5px solid #596CAD` with a subtle `0 0 0 3px rgba(89, 108, 173, 0.15)` focus ring.

### Content Cards
- Background `#FFFFFF`, border-radius `16px`, border `1px solid #ECEFF7`, shadow Level 1 (`0 4px 16px rgba(30, 36, 56, 0.05)`), internal padding `16px`.
- Book thumbnails use a `12px` corner radius with an inner hairline border (`1px solid #ECEFF7`).
- Price tags inside cards use `price-exchange` (`15px` Bold) with `tabular-nums`.

### Anti-Scam Alert Banner
- Dedicated high-prominence container positioned directly within transaction and chat views.
- Background `--alert-bg` (`#FDE8E8`), border `1.5px solid #B42318`, border-radius `14px`, padding `12px 14px`, shadow Level 3.
- Features a `20 × 20 px` warning triangle in `--alert-border` (`#B42318`), headline copy in `--alert-text` (`#912018`), and explanatory guidance in Deep Navy Ink (`#1E2438`).

### Bottom Navigation Bar
- Height `64px`, floating immediately above the `34px` bottom safe area. Surface uses `rgba(255, 255, 255, 0.94)` with `backdrop-filter: blur(16px)`, upper border `1px solid #ECEFF7`, and shadow Level 2 (`0 -4px 20px rgba(30, 36, 56, 0.06)`).
- Standard tab items feature `24px` monoline icons with active color `--brand-primary` (`#596CAD`) and inactive color `--text-muted` (`#6E768F`).
- **Center "Đăng sách" Button:** A `48 × 48 px` squircle container elevated with an `8px` vertical upward lift, filled with `--brand-primary` (`#596CAD`) and displaying a pure white plus/camera glyph.
```
