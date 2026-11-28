<!-- Improved compatibility of back to top link: See: https://github.com/othneildrew/Best-README-Template/pull/73 -->
<a id="readme-top"></a>

<!-- PROJECT SHIELDS -->
<div align="center">

[![Contributors][contributors-shield]][contributors-url]
[![Forks][forks-shield]][forks-url]
[![Stargazers][stars-shield]][stars-url]
[![Issues][issues-shield]][issues-url]
[![MIT License][license-shield]][license-url]

[![Flutter][flutter-status-shield]][Flutter-url]
[![UI Screens][screens-shield]](assets/docs/README.md)
[![Tests][tests-shield]](#usage)

</div>

<!-- PROJECT LOGO -->
<br />
<div align="center">
  <a href="https://github.com/cthanhdev/UniBook">
    <img src="assets/brand/unibook-logo.png" alt="UniBook Logo" width="96" height="96">
  </a>

  <h3 align="center">UniBook — Campus Exchange</h3>

  <p align="center">
    A student-verified university textbook exchange platform for buying, 1–1 swapping, and gifting textbooks with full condition transparency, next-semester course matching, and real-time anti-scam protection.
    <br />
    <a href="assets/docs/README.md"><strong>Explore the UI Catalog &amp; Docs »</strong></a>
    <br />
    <br />
    <a href="assets/index.html">View UI Gallery</a>
    &middot;
    <a href="assets/docs/DESIGN-SYSTEM.md">Design System v2.0</a>
    &middot;
    <a href="https://github.com/cthanhdev/UniBook/issues/new?labels=bug">Report Bug</a>
    &middot;
    <a href="https://github.com/cthanhdev/UniBook/issues/new?labels=enhancement">Request Feature</a>
  </p>
</div>

<!-- TABLE OF CONTENTS -->
<details>
  <summary>Table of Contents</summary>
  <ol>
    <li>
      <a href="#about-the-project">About The Project</a>
      <ul>
        <li><a href="#project-status">Project Status</a></li>
        <li><a href="#core-features">Core Features</a></li>
        <li><a href="#anti-stuck--3-tier-rollback-ux">Anti-Stuck &amp; 3-Tier Rollback UX</a></li>
        <li><a href="#system-architecture">System Architecture</a></li>
        <li><a href="#repository-structure">Repository Structure</a></li>
        <li><a href="#built-with">Built With</a></li>
      </ul>
    </li>
    <li>
      <a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li>
      <a href="#usage">Usage</a>
      <ul>
        <li><a href="#running-the-flutter-mobile-app">Running the Flutter Mobile App</a></li>
        <li><a href="#exploring-the-76-screen-ui-design-kit">Exploring the 76-Screen UI Design Kit</a></li>
        <li><a href="#running-static-analysis--test-suite">Running Static Analysis &amp; Test Suite</a></li>
      </ul>
    </li>
    <li><a href="#roadmap">Roadmap</a></li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#license">License</a></li>
    <li><a href="#contact">Contact</a></li>
    <li><a href="#acknowledgments">Acknowledgments</a></li>
  </ol>
</details>

<!-- ABOUT THE PROJECT -->
## About The Project

[![UniBook UI Showcase — 76 Light & Dark Screen Pairs][product-screenshot]](assets/unibook-ui-showcase.png)

Buying and reselling university textbooks through generic social groups often leaves students dealing with unverified accounts, vague book condition claims ("99% new" with heavily marked pages), mismatched course editions, and upfront deposit scams.

**UniBook Campus Exchange** solves these problems with a campus-scoped, student-verified mobile marketplace:

* **Verified Campus Trust**: Students authenticate with their university `.edu.vn` email + Student ID (MSSV) + 6-digit OTP, or via a fallback front-of-Student-ID-card upload with automated sensitive PII masking and 24-hour review.
* **Radical Textbook Transparency**: Every **Textbook Listing** requires an official **Course Code** (e.g., `CO2003`, `MT1005`), quantitative **Condition Percentage** (`tabular-nums`), real photos, a dark anti-glare **Highlight Page Inspector** (`1.5×`–`2.5×` zoom), and clear **Bundled Freebie** badges (printed slides, exam review sheets, flashcards).
* **Zero Cold Start**: Immediately after verification, students pick their upcoming semester's **Course Codes** to unlock **Next-Semester Auto-Match** recommendations instead of browsing a generic feed.
* **Safe Handover & Anti-Scam Guardrail**: Built-in **Safe Chat** pins the active textbook at the top, detects bank account numbers and VietQR deposit demands in real time (Elevation Level 3 alert + instant report/block), and supports **Campus Meetup** at safe campus landmarks (`2 km` radius) or **Co-Inspection COD** (`0đ` upfront deposit, mandatory open-box inspection before payment).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Project Status

| Workstream | Status | Details |
| :--- | :---: | :--- |
| **UI Design Kit & Design System v2.0** | `Completed` | **76 independent screens** (`76` Light + `76` Dark = **152 HTML files**, `390 × 844 px`), **144 Apple-HIG SVG icons** (`138` UI + `6` Semantic), interactive Light/Dark/2-up gallery (`assets/index.html`), and full poster showcase. |
| **Flutter Mobile App (`mobile/`)** | `Completed (Mock-Ready)` | **76/76 screens** implemented across 10 production feature modules + `47/47` Mock API contracts (`M-APP-01`..`M-SETT-05`) behind clean Riverpod repository interfaces, Apple-Spring motion system, 5-Wave UX/A11y audit remediation, **`0` analyzer issues**, and **`180/180` tests passing**. |
| **Production Backend (`backend/`)** | `Planned (Spec Ready)` | Architecture finalized (**4-Block Docker Stack**: Cloudflare Pingora + Spring Boot Modular Monolith `x2+` replicas + PostgreSQL 16+ + internal Python OpenCV/EasyOCR) with an 8-phase implementation roadmap ready to start at Phase 0. |

### Core Features

1. **Identity Verification & Access Control (`01`–`02`)**: `.edu.vn` + MSSV OTP verification (`5m` TTL, `15:00` lockout after 5 failed attempts), fallback Student ID card upload with PII redaction, read-only preview mode with draft-preserving `403` action gates, and in-place `401` re-authentication.
2. **Campus Discovery & Next-Semester Auto-Match (`03`)**: Campus-scoped home feed (`CS1`/`CS2`), advanced filter bottom sheet with live confirm-by-preview counts, **Next-Semester Auto-Match** grouped by **Course Code**, offline cache differentiation, and one-tap restock alerts.
3. **Transparent Textbook Detail & Highlight Page Inspector (`04`)**: Quantitative **Condition Percentage**, interactive dark-canvas **Highlight Page Inspector** (`1.0×` / `1.5×` / `2.5×` zoom with `Hero` transition), **Bundled Freebie** details, saved favorites with two-way optimistic sync, and sold/`404` same-course alternatives.
4. **2-Step Listing Wizard, 1–1 Textbook Swap & Storefront (`05`, `07`)**: Guided 2-step posting for **Sell**, **1–1 Textbook Swap** (with dynamic `±` price delta), or **Freebie (`0đ`)**, course price guides, `15s` upload timeout offline draft recovery, 4-tab storefront (**Active / Drafts / Sold & Swapped / 30-Day Trash**), and seller reputation profiles (`4.9★`).
5. **Safe Chat, Anti-Scam Guardrail & Handover (`06`)**: Book-pinned Safe Chat with offline retry queue, real-time **Anti-Scam Guardrail** blocking bank account/QR deposit requests, two-way **1–1 Textbook Swap** cards (`24h` auto-expire), **Campus Meetup** scheduling (reschedule, cancel, delay ping, `20m`-gated No-show), and **Co-Inspection COD** (`0đ` deposit, `0đ` reject-return with photo evidence) + two-way transaction ratings.
6. **Safety Center, Notifications & Privacy (`08`)**: Unread-filtered Notification Center, immutable Activity Log (Audit Trail), `2h` SLA violation reporting & two-way account blocking, remote device session revocation, personal data export, and 14-day grace-period account deletion.

### Anti-Stuck & 3-Tier Rollback UX

Every flow in UniBook follows a **Zero Dead-End** and **3-Tier Risk & Rollback** discipline:

| Risk Tier | Safeguard Mechanism | Examples in UniBook |
| :---: | :--- | :--- |
| **Tier 1 (Low Risk)** | **Optimistic UI (`< 100ms`) + `8s` Undo Snackbar** (auto-rollback on API error) | Toggling favorites, temporarily hiding a listing, adding/removing next-semester courses, switching campus (`CS1`/`CS2`), clearing filters, marking all notifications read. |
| **Tier 2 (Medium Risk)** | **30-Day Soft-Delete Trash & Automatic State Rollback** | Deleting a listing moves it to 30-day Trash (blocked with `409` if an active handover exists); cancelling a Swap, Campus Meetup, or pre-pickup COD automatically restores listing status to `ACTIVE`; 1-tap reopen from Sold. |
| **Tier 3 (High / Irreversible)** | **Friction Confirmation Modal (no playful bounce, explicit checklist/typed input)** | Confirming final book handover/payment (3-item checklist), rejecting Co-Inspection COD with evidence photos, permanently deleting a trashed listing (type **Course Code**), requesting account deletion (type MSSV + `14`-day grace window). |

### System Architecture

UniBook uses an **Android-First, Portable Flutter client** (zero Android hardcoding — dynamic `SafeArea`/`MediaQuery`, `48 × 48 dp` touch targets, `PopScope` predictive back, OS adapters isolated in the data layer) paired with a planned **4-Block Docker Backend** designed for multi-replica scale without Redis or MinIO:

```mermaid
flowchart TD
    Mobile["Flutter Mobile Client (Implemented — mobile/)\nAndroid-First Portable • Light & Dark Design System v2.0\nRiverpod • go_router • flutter_svg • Apple-Spring Motion\n47/47 Mock Contracts (Switchable via useMockApi = false)"]
    AdminWeb["Lightweight Web Admin UI (Planned)\nBQT Moderation Console (/admin/**)"]

    subgraph Docker["Target Production Backend — 4 Core Docker Blocks (Planned)"]
        Pingora["1. Cloudflare Pingora (Rust Edge Gateway)\nReverse Proxy • Round-Robin/P2C Load Balancer + Health Check\n/ws Upgrade • pingora-limits Rate Limit • 15s Timeout • TLS"]

        subgraph SpringPool["2. Spring Boot 3.4+ Modular Monolith (Java 21 LTS, Gradle, Flyway)"]
            S1["spring-api-1\n8 Domain Modules • STOMP • Signed Media • Admin UI"]
            S2["spring-api-2\n8 Domain Modules • STOMP • Signed Media • Admin UI"]
        end

        PG[("3. PostgreSQL 16+\nACID Primary DB • pg_trgm/unaccent\nOTP/Lockout • Device Sessions • Idempotency\nLISTEN/NOTIFY Relay • ocr_jobs (SKIP LOCKED)")]

        OCR["4. Python CV/OCR (Internal-Only)\nFastAPI + Worker • OpenCV (Blur/Glare/PII Mask/VietQR)\n+ EasyOCR (vi + en) • CPU Default / Optional CUDA"]

        Vol[("Shared Docker Volume (unibook_media)\npublic/listings • private/id-cards, safety & chat")]
    end

    Mobile <-->|"HTTPS REST + STOMP /ws + Signed PUT"| Pingora
    AdminWeb <--> Pingora
    Pingora <--> S1
    Pingora <--> S2
    S1 <--> PG
    S2 <--> PG
    S1 <--> Vol
    S2 <--> Vol
    S1 -->|"Sync HTTP (ID Precheck & Chat Anti-Scam Gate)"| OCR
    S2 -->|"Sync HTTP (ID Precheck & Chat Anti-Scam Gate)"| OCR
    OCR <-->|"Async Queue (SKIP LOCKED + LISTEN/NOTIFY)"| PG
    OCR <--> Vol
```

### Repository Structure

```text
UniBook/
├── assets/                          # UI Design Kit v2.0 (100% Offline-Ready)
│   ├── index.html                   # Interactive gallery (Light / Dark / 2-up comparison)
│   ├── unibook-ui-showcase.png      # Full poster of 76 Light/Dark pairs (3840 × 8475 px)
│   ├── brand/                       # Master vector logos (Light & Dark SVG + PNG)
│   ├── docs/                        # Public DESIGN-SYSTEM.md & 76-screen README.md catalog
│   ├── icons/                       # 138 UI SVG icons + 6 Semantic SVG icons + gallery & manifest
│   └── screens/
│       ├── light/                   # 76 Light Mode screens across 8 modules (01-* .. 08-*)
│       └── dark/                    # 76 Dark Mode screens (100% DOM & content parity)
├── mobile/                          # Flutter Mobile Application (Implemented — 76/76 screens)
│   ├── assets/                      # Self-contained SVG brand/icons + offline Plus Jakarta Sans TTF
│   ├── lib/
│   │   ├── app.dart                 # GoRouter & global theme/motion/blur Riverpod providers
│   │   ├── core/                    # Design tokens, Apple-Spring motion, shared widgets, Mock Harness
│   │   └── features/                # 10 production modules (splash, auth, discovery, book_detail,
│   │                                # listing_wizard, profile_storefront, safe_chat, handover,
│   │                                # safety, settings_notifications) + debug-only dev/
│   └── test/                        # 15 test suites (180 passing unit, widget, flow & a11y tests)
└── backend/                         # (Planned — Phase 0..7) 4-Block Docker Backend Monorepo
                                     # gateway-pingora/ • api-spring/ • ocr-python/ • docker-compose.yml
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Built With

**Implemented (Mobile Client & UI Design Kit)**

* [![Flutter][Flutter-badge]][Flutter-url]
* [![Dart][Dart-badge]][Dart-url]
* [![Riverpod][Riverpod-badge]][Riverpod-url]
* [![GoRouter][GoRouter-badge]][GoRouter-url]
* [![HTML5][HTML5-badge]][HTML5-url]
* [![TailwindCSS][Tailwind-badge]][Tailwind-url]

**Target Production Backend (Planned Architecture)**

* [![Rust][Rust-badge]][Rust-url]
* [![Spring Boot][SpringBoot-badge]][SpringBoot-url]
* [![Java 21][Java-badge]][Java-url]
* [![PostgreSQL][Postgres-badge]][Postgres-url]
* [![FastAPI][FastAPI-badge]][FastAPI-url]
* [![OpenCV][OpenCV-badge]][OpenCV-url]
* [![Docker][Docker-badge]][Docker-url]

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- GETTING STARTED -->
## Getting Started

Follow these steps to run the **UniBook Flutter mobile application** or preview the **76-screen UI Design Kit** locally.

### Prerequisites

* **Flutter SDK** `3.50+` (Dart SDK `^3.14.0`) — [Install Flutter](https://docs.flutter.dev/get-started/install)
  ```sh
  flutter --version
  flutter doctor
  ```
* **Target Device / Emulator**: Android Emulator or physical Android device (recommended — Android-first), or Chrome/Desktop for quick portable preview.
* **Git** and any modern browser (Chrome, Edge, Firefox) for browsing the offline HTML UI Design Kit.
* *(Upcoming — Backend Phase 0+)* **Docker & Docker Compose** for booting the 4-block backend stack (`gateway-pingora`, `spring-api`, `postgres`, `ocr-python`).

### Installation

1. Clone the repository:
   ```sh
   git clone https://github.com/cthanhdev/UniBook.git
   cd UniBook
   ```
2. Install Flutter dependencies inside `mobile/`:
   ```sh
   cd mobile
   flutter pub get
   ```
3. Verify the installation with static analysis and tests:
   ```sh
   flutter analyze
   flutter test
   ```
4. Launch the mobile app:
   ```sh
   flutter run
   ```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- USAGE EXAMPLES -->
## Usage

### Running the Flutter Mobile App

By default, the mobile app launches at `/splash` and runs against the built-in **Mock API Harness** (`mobile/lib/core/network/`), allowing every flow across all **76 screens** to be tested end-to-end without a running server:

* **Launch on Android (primary target)**:
  ```sh
  cd mobile
  flutter run -d android
  ```
* **Mock OTP Verification Test Codes** (for trying the `.edu.vn` verification flow locally):
  * Enter any supported `.edu.vn` email and Student ID (MSSV `>= 5` chars).
  * Use `123456` for a valid OTP, `000000` to trigger the expired OTP state, or submit invalid codes 5 times to test the `15:00` OTP lockout sheet (`02-12`).
* **Debug-Only Component & Motion Lab (`/dev/components`)**:
  * Available in debug builds (`kDebugMode`) to inspect shared components in Light & Dark modes, test **Apple-Spring** physics, toggle `Reduce Motion` and `Glass Blur (PERF-05)`, and inject simulated faults (`Offline`, `401 Session Expired`, `403 Unverified Gate`, `15s Upload Timeout`, `OTP Lockout`).
* **Offline-First Design Guarantees**:
  * All `5` weights of `Plus Jakarta Sans` (`400`–`800`), `2` vector brand logos, and `144` SVG icons are bundled locally inside `mobile/assets/` — zero external font or image network dependencies.

### Exploring the 76-Screen UI Design Kit

1. **Interactive Gallery (Light / Dark / 2-up Comparison)**: Open [`assets/index.html`](assets/index.html) in Chrome or Edge (or via Live Server) to filter all 76 screens by module or UI state (`Core`, `Modal`, `Success`, `Loading`, `Skeleton`, `Empty`, `Error`, `Safety`, `Offline`) and compare Light vs. Dark side-by-side.
2. **SVG Icon Library**: Open [`assets/icons/index.html`](assets/icons/index.html) to browse and search all **144 SVG icons** (`138` UI + `6` Semantic) styled to Apple HIG (`24 × 24`, `1.75px` stroke, zero `#000000`).
3. **Figma Import (`html.to.design`)**: Append `?embed=1` to any screen URL inside `assets/screens/light/` or `assets/screens/dark/` to render a clean, frameless `390 × 844 px` viewport.

#### Module Overview (76 Screens / 152 HTML Files)

| # | Module | Screens | Highlights |
| :-: | :--- | :-: | :--- |
| **01** | Brand Splash & Onboarding | `5` | Animated brand splash, 3-step onboarding carousel, notification permission prompt |
| **02** | Onboarding & Student Verification | `13` | `.edu.vn` + MSSV OTP, fallback Student ID card upload (`24h`), `401` re-auth / `15:00` lockout, `403` action gate |
| **03** | Discovery & Next-Semester Auto-Match | `8` | Campus home feed, advanced filter sheet, next-semester course grouping, CLS=0 skeleton & offline cache |
| **04** | Book Detail & Transparency | `7` | `%` condition, dark-canvas Highlight Page Inspector (`1.5×`), favorites, sold & `404` course alternatives |
| **05** | Book Listing, 1–1 Swap & Storefront | `11` | 2-step listing wizard (Sell/Swap/Freebie), `15s` offline draft recovery, 1–1 swap sheet, 30-day Trash & `8s` Undo |
| **06** | Safe Chat, Anti-Scam & Handover | `16` | Book-pinned chat, offline queue, Level 3 Anti-Scam alert, Swap cards, Campus Meetup exceptions, Co-Inspection COD `0đ` |
| **07** | Profile, Reputation & Safety | `10` | Student profile hub, active storefront, 5-star ratings, report & block scammer (`2h` SLA), public seller profile |
| **08** | Notifications, Settings & Reviews | `6` | Notification center, Activity Log audit trail, `2 km` campus switcher, Safety Center, device sessions & 14-day deletion |

_For the complete 76-screen directory with direct links to every screen, see [`assets/docs/README.md`](assets/docs/README.md) and [`assets/docs/DESIGN-SYSTEM.md`](assets/docs/DESIGN-SYSTEM.md)._

### Running Static Analysis & Test Suite

The mobile test suite covers all 11 implementation clusters plus a dedicated **UX/UI Audit Remediation Suite** (`mobile/test/core/audit_remediation_verification_test.dart`) verifying WCAG 2.2 AA Light/Dark contrast, `>= 48 × 48 dp` touch targets, `TextScaler 1.5×–2.0×` responsiveness on `360 × 780`, and critical safety regressions:

```sh
cd mobile
flutter analyze
flutter test
```

Expected output: `No issues found!` and `180/180` tests passing across `15` test files.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ROADMAP -->
## Roadmap

### Completed Milestones

- [x] **UniBook UI Design System v2.0** — Unified Light (*Academic Cloud & Ink*) & Dark (*Midnight Academic Ink & Slate*) tokens with zero `#000000`, `Plus Jakarta Sans` + `tabular-nums`, and **144 SVG icons**
- [x] **76-Screen Interactive UI Kit (`152` HTML files)** — Core flows + 10 Anti-Stuck & Rollback screens with Light/Dark/2-up gallery and Figma `?embed=1` support
- [x] **Flutter Mobile Foundation & Apple-Spring Motion** — Reusable 5-layer shared widget kit, interruptible spring physics, `Reduce Motion`, `PERF-05` blur guard, and `MockEnvironmentConfig` fault harness
- [x] **Full Frontend Implementation (`76/76` Screens, Clusters 1–11)** — All 10 production feature modules and `47/47` Mock API contracts (`M-APP-01`..`M-SETT-05`)
- [x] **5-Wave UX/UI & Accessibility Audit Remediation** — WCAG 2.2 AA contrast, offline `.ttf` fonts, `48 × 48 dp` touch targets, responsive `1.5×–2.0×` text scaling, and `180/180` passing tests
- [x] **Backend Core Architecture Specification** — Finalized 4-block Docker stack (`Pingora + Spring Boot + PostgreSQL 16+ + Python OpenCV/EasyOCR`)

### Planned — Backend & Production Integration

- [ ] **Phase 0: Infrastructure Skeleton & 4-Block Docker Boot** — `backend/docker-compose.yml`, Cloudflare Pingora LB + active health check + `pingora-limits`, `spring-api-1`/`spring-api-2`, PostgreSQL 16+ + Flyway, and pre-baked Python EasyOCR warm-up
- [ ] **Phase 1: Auth, `.edu.vn` OTP, Device Sessions & Signed Media** — JWT + PostgreSQL session revocation via `LISTEN/NOTIFY`, `Idempotency-Key` filter, and 2-step HMAC-signed upload on Shared Volume
- [ ] **Phase 2: Python CV/OCR Pipeline 1 (Student ID Verification)** — Sync `< 300ms` OpenCV blur/glare check & PII masking (deleting raw images immediately) + async `SKIP LOCKED` EasyOCR (`vi`+`en`) 3-tier confidence gate
- [ ] **Phase 3: Catalog, Discovery & Next-Semester Auto-Match** — Vietnamese accent-insensitive search (`pg_trgm` + `unaccent`), confirm-by-preview filter counts, and 30-day Trash lifecycle
- [ ] **Phase 4: Safe Chat STOMP (`/ws`) & Anti-Scam Image Gate** — Multi-replica STOMP relay via `LISTEN/NOTIFY`, synchronous OpenCV VietQR + EasyOCR bank/deposit scanner blocking scam images before delivery, and atomic 1–1 Swap locks
- [ ] **Phase 5: Handover (Campus Meetup & Simulated Co-Inspection COD) & Reviews** — Atomic `SELECT FOR UPDATE` anti-double-sell/swap locks, automatic rollback to `ACTIVE` on cancellation, and duplicate-safe ratings
- [ ] **Phase 6: Safety Moderation, Audit Trail, Privacy & Web Admin UI (`/admin/**`)** — BQT moderation console for `PENDING_24H` ID cards & `SLA 2h` reports, personal data export, and 14-day account deletion
- [ ] **Phase 7: Flutter `Remote*Repository` Wiring & Full E2E Verification** — Implement `Dio`, `StompClient`, `Drift`, and `FlutterSecureStorage` repositories, flip `useMockApi = false`, and verify all 7 Anti-Stuck/Rollback flows end-to-end
- [ ] **Future Enhancements (Phase 2+)**
  - [ ] Automated textbook cover OCR for Course Code & title suggestion
  - [ ] Commercial shipping carrier integrations (GHN, GHTK, ViettelPost) behind `CarrierAdapter`

See the [open issues](https://github.com/cthanhdev/UniBook/issues) for a full list of proposed features and known issues.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- CONTRIBUTING -->
## Contributing

Contributions are what make the open source community such an amazing place to learn, inspire, and create. Any contributions you make are **greatly appreciated**.

If you have a suggestion that would make UniBook better, please fork the repo and create a pull request, or open an issue with the `enhancement` tag.

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Make sure your changes uphold project guardrails:
   * Never use pure black (`#000000`) — use the Light & Dark design tokens in `mobile/lib/core/theme/`
   * Keep numeric prices, `%` conditions, ratings, and countdowns formatted with `tabular-nums`
   * Maintain `>= 48 × 48 dp` interactive touch targets and portable `SafeArea`/`MediaQuery` layouts
   * Ensure `flutter analyze` reports `0` issues and `flutter test` passes completely
4. Commit your Changes (`git commit -m 'feat: add AmazingFeature'`)
5. Push to the Branch (`git push origin feature/AmazingFeature`)
6. Open a Pull Request

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Top contributors:

<a href="https://github.com/cthanhdev/UniBook/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=cthanhdev/UniBook" alt="contrib.rocks image" />
</a>

<!-- LICENSE -->
## License

Distributed under the MIT License. See `LICENSE` for more information.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- CONTACT -->
## Contact

**Phi Cong Thanh** — [@cthanhdev](https://github.com/cthanhdev) — phicongthanh2007@gmail.com

Project Link: [https://github.com/cthanhdev/UniBook](https://github.com/cthanhdev/UniBook)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ACKNOWLEDGMENTS -->
## Acknowledgments

* [Best-README-Template](https://github.com/othneildrew/Best-README-Template) — README structure and conventions
* [Shields.io](https://shields.io) — Repository and tech-stack badges
* [Google Stitch](https://stitch.google.com) — Initial UI exploration foundation
* [Plus Jakarta Sans](https://fonts.google.com/specimen/Plus+Jakarta+Sans) & [Material Symbols](https://fonts.google.com/icons) — Typography and icon geometry references
* [Flutter](https://flutter.dev), [Riverpod](https://riverpod.dev), & [GoRouter](https://pub.dev/packages/go_router) — Portable mobile client foundation
* [Cloudflare Pingora](https://github.com/cloudflare/pingora), [Spring Boot](https://spring.io/projects/spring-boot), [PostgreSQL](https://www.postgresql.org), [OpenCV](https://opencv.org), & [EasyOCR](https://github.com/JaidedAI/EasyOCR) — Target backend architecture stack

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- MARKDOWN LINKS & IMAGES -->
<!-- https://www.markdownguide.org/basic-syntax/#reference-style-links -->
[contributors-shield]: https://img.shields.io/github/contributors/cthanhdev/UniBook.svg?style=for-the-badge
[contributors-url]: https://github.com/cthanhdev/UniBook/graphs/contributors
[forks-shield]: https://img.shields.io/github/forks/cthanhdev/UniBook.svg?style=for-the-badge
[forks-url]: https://github.com/cthanhdev/UniBook/network/members
[stars-shield]: https://img.shields.io/github/stars/cthanhdev/UniBook.svg?style=for-the-badge
[stars-url]: https://github.com/cthanhdev/UniBook/stargazers
[issues-shield]: https://img.shields.io/github/issues/cthanhdev/UniBook.svg?style=for-the-badge
[issues-url]: https://github.com/cthanhdev/UniBook/issues
[license-shield]: https://img.shields.io/github/license/cthanhdev/UniBook.svg?style=for-the-badge
[license-url]: https://github.com/cthanhdev/UniBook/blob/develop/LICENSE
[flutter-status-shield]: https://img.shields.io/badge/Flutter-3.50+-02569B?style=for-the-badge&logo=flutter&logoColor=white
[screens-shield]: https://img.shields.io/badge/Screens-76%2F76%20Light%20%26%20Dark-596CAD?style=for-the-badge
[tests-shield]: https://img.shields.io/badge/Tests-180%2F180%20Passing-194D33?style=for-the-badge
[product-screenshot]: assets/unibook-ui-showcase.png

<!-- Built With Badges -->
[Flutter-badge]: https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white
[Flutter-url]: https://flutter.dev/
[Dart-badge]: https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white
[Dart-url]: https://dart.dev/
[Riverpod-badge]: https://img.shields.io/badge/Riverpod-2D3748?style=for-the-badge&logo=dart&logoColor=40C4FF
[Riverpod-url]: https://riverpod.dev/
[GoRouter-badge]: https://img.shields.io/badge/GoRouter-02569B?style=for-the-badge&logo=flutter&logoColor=white
[GoRouter-url]: https://pub.dev/packages/go_router
[HTML5-badge]: https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&logo=html5&logoColor=white
[HTML5-url]: https://developer.mozilla.org/en-US/docs/Web/HTML
[Tailwind-badge]: https://img.shields.io/badge/Tailwind_CSS-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white
[Tailwind-url]: https://tailwindcss.com/
[Rust-badge]: https://img.shields.io/badge/Cloudflare_Pingora_%28Rust%29-CE422B?style=for-the-badge&logo=rust&logoColor=white
[Rust-url]: https://github.com/cloudflare/pingora
[SpringBoot-badge]: https://img.shields.io/badge/Spring_Boot_3.4+-6DB33F?style=for-the-badge&logo=springboot&logoColor=white
[SpringBoot-url]: https://spring.io/projects/spring-boot
[Java-badge]: https://img.shields.io/badge/Java_21_LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white
[Java-url]: https://openjdk.org/projects/jdk/21/
[Postgres-badge]: https://img.shields.io/badge/PostgreSQL_16+-4169E1?style=for-the-badge&logo=postgresql&logoColor=white
[Postgres-url]: https://www.postgresql.org/
[FastAPI-badge]: https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white
[FastAPI-url]: https://fastapi.tiangolo.com/
[OpenCV-badge]: https://img.shields.io/badge/OpenCV_%2B_EasyOCR-5C3EE8?style=for-the-badge&logo=opencv&logoColor=white
[OpenCV-url]: https://opencv.org/
[Docker-badge]: https://img.shields.io/badge/Docker_Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white
[Docker-url]: https://www.docker.com/
