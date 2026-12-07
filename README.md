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
[![Spring Boot][spring-status-shield]][SpringBoot-url]
[![UI Screens][screens-shield]](assets/docs/README.md)
[![Tests][tests-shield]](#running-static-analysis--test-suites)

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
        <li><a href="#mode-a-running-flutter-offline-mock-mode">Mode A: Running Flutter (Offline Mock Mode)</a></li>
        <li><a href="#mode-b-running-full-hybrid-lab-docker--spring-boot--flutter">Mode B: Running Full Hybrid LAB (Docker + Spring Boot + Flutter)</a></li>
        <li><a href="#exploring-the-76-screen-ui-design-kit">Exploring the 76-Screen UI Design Kit</a></li>
        <li><a href="#running-static-analysis--test-suites">Running Static Analysis &amp; Test Suites</a></li>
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
| **Flutter Mobile App (`mobile/`)** | `Completed (Mock + Hybrid)` | **76/76 screens** across 10 feature modules: **6 Hybrid `Remote*Repository` (`Dio` + `flutter_secure_storage`)** toggled via `--dart-define=USE_MOCK_API=false`, **4 Mock-only modules** (`safe_chat`, `handover`, `safety`, `settings_notifications`), Apple-Spring motion system, **`0` analyzer issues**, and **`191/191` tests passing** (`17` test files). |
| **Spring Boot Backend LAB (`backend/`)** | `Completed (Phases 1–7)` | **Spring Boot 3.4.3** (Java `21`), 2-container Docker stack (`postgres:16-alpine` + `cgr.dev/chainguard/minio:latest`), JWT Access/Refresh + `.edu.vn` OTP + MinIO Presigned URLs (`unibook-public` / `unibook-private`), `36` REST endpoints across 9 controllers, Swagger UI, `.http` smoke scripts, and **`36/36` passing integration tests** (`9` test classes). |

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

UniBook runs in **Hybrid LAB Mode**: an **Android-First, Portable Flutter client** (dynamic `SafeArea`/`MediaQuery`, `48 × 48 dp` touch targets, `PopScope` predictive back) connecting its **6 core data domains** (`splash`, `auth`, `discovery`, `book_detail`, `listing_wizard`, `profile_storefront`) to a **Spring Boot 3.4.3 + PostgreSQL 16 + MinIO** backend via `Dio` + `flutter_secure_storage`, while keeping `4` non-LAB domains (`safe_chat`, `handover`, `safety`, `settings_notifications`) cleanly on Mock repositories:

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile App (mobile/)"]
        Remote["6 Remote*Repositories (Dio + SecureStorage)\nsplash • auth • discovery • book_detail • listing_wizard • profile_storefront"]
        Mock["4 Mock*Repositories (Offline Harness)\nsafe_chat • handover • safety • settings_notifications"]
    end

    subgraph Backend["Spring Boot 3.4.3 Backend LAB (backend/ :8080)"]
        Security["SecurityConfig + JwtAuthenticationFilter (Access 30m / Refresh 7d)"]
        Api["9 REST Controllers + Swagger UI (/swagger-ui.html)\nGlobalExceptionHandler (401/403/404/409/422/429)"]
        Services["Catalog • Auth/OTP • Verification • Discovery\nBookDetail • ListingManage • Profile • Media • DevLab"]
        Security --> Api --> Services
    end

    subgraph Infra["Docker Compose (2 Containers)"]
        PG[("PostgreSQL 16 (:5432)\nJPA + Idempotent DataSeeder")]
        MinIO[("MinIO S3 (:9000 / Console :9001)\nunibook-public & unibook-private")]
    end

    Remote -- "HTTPS/HTTP REST + Bearer JWT" --> Security
    Remote -- "Direct SigV4 Presigned PUT (15s timeout)" --> MinIO
    Services --> PG
    Services -- "Presign & Cleanup" --> MinIO
```

_For the full LAB technical specification and planned multi-replica scale-out (`Pingora` + `Python OpenCV/EasyOCR`), see [`docs/backend/LAB-BACKEND-SPEC.md`](docs/backend/LAB-BACKEND-SPEC.md) and [`docs/adr/`](docs/adr/)._

### Repository Structure

```text
UniBook/
├── assets/                          # UI Design Kit v2.0 (100% Offline-Ready)
│   ├── index.html                   # Interactive gallery (Light / Dark / 2-up comparison)
│   ├── unibook-ui-showcase.png      # Full poster of 76 Light/Dark pairs (3840 × 8475 px)
│   ├── brand/                       # Master vector logos (Light & Dark SVG + PNG)
│   ├── docs/                        # Public DESIGN-SYSTEM.md & 76-screen README.md catalog
│   ├── icons/                       # 138 UI SVG icons + 6 Semantic SVG icons + gallery & manifest
│   └── screens/                     # 76 Light + 76 Dark HTML screens across 8 modules (01-*..08-*)
├── backend/                         # Spring Boot 3.4.3 Backend LAB (Phases 1–7 Complete)
│   ├── docker-compose.yml           # 2-container infra: postgres:16-alpine & Chainguard MinIO
│   ├── .env.example                 # Copy to .env before running (DB, MinIO, JWT, CORS)
│   ├── mvnw / mvnw.cmd              # Maven Wrapper (no pre-installed Maven required)
│   ├── http/                        # 7 smoke-test suites (phase1-smoke.http .. phase7-storefront-profile.http)
│   ├── src/main/java/com/unibook/lab/
│   │   ├── config/                  # CORS, MinIO client/bucket bootstrap, OpenAPI Swagger config
│   │   ├── controller/              # 9 REST controllers (Auth, Catalog, Discovery, Listing, Media, ...)
│   │   ├── entity/ & repository/    # 13 JPA entities & Spring Data JPA repositories
│   │   ├── security/                # Stateless JWT filter, token service, SecurityConfig
│   │   ├── service/ & seed/         # Business logic, MinIO presign/delete, idempotent DataSeeder
│   │   └── exception/               # Unified ApiErrorResponse matching AppApiException
│   └── src/test/java/com/unibook/lab/ # 9 integration test classes (36/36 tests passing on H2)
├── mobile/                          # Flutter Mobile App (76/76 screens, Hybrid + Mock)
│   ├── assets/                      # Self-contained SVG brand/icons + offline Plus Jakarta Sans TTF
│   ├── lib/
│   │   ├── app.dart                 # GoRouter & global theme/motion/blur Riverpod providers
│   │   ├── core/network/            # ApiConfig, TokenStorage, ApiClient (Dio + 401 refresh), Mock Harness
│   │   └── features/                # 10 production modules (6 Remote + 4 Mock) + debug-only dev/
│   └── test/                        # 17 test suites (191 passing unit, DTO, widget, flow & a11y tests)
└── docs/
    ├── adr/                         # Architecture Decision Records (ADR-0001 & ADR-0002)
    └── backend/                     # LAB-BACKEND-SPEC.md & phase-01..09 specification files
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Built With

**Mobile & Design Kit**

* [![Flutter][Flutter-badge]][Flutter-url]
* [![Dart][Dart-badge]][Dart-url]
* [![Riverpod][Riverpod-badge]][Riverpod-url]
* [![GoRouter][GoRouter-badge]][GoRouter-url]
* [![Dio][Dio-badge]][Dio-url]
* [![HTML5][HTML5-badge]][HTML5-url]
* [![TailwindCSS][Tailwind-badge]][Tailwind-url]

**Backend LAB Stack**

* [![Spring Boot][SpringBoot-badge]][SpringBoot-url]
* [![Java 21][Java-badge]][Java-url]
* [![PostgreSQL][Postgres-badge]][Postgres-url]
* [![MinIO][Minio-badge]][Minio-url]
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
* **Java 21 LTS** (required for running `backend/` via Maven Wrapper; no standalone Maven install needed).
* **Docker Desktop / Docker Engine** (required only for **Mode B** Full Hybrid LAB to run PostgreSQL 16 & MinIO).
* **Target Device / Emulator**: Android Emulator or physical Android device (recommended — Android-first), or Chrome/Desktop for quick portable preview.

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
3. *(For Full Backend + Hybrid Mode)* Prepare `backend/.env` from `backend/.env.example`:
   ```powershell
   # Windows PowerShell
   cd ..\backend
   Copy-Item .env.example .env
   ```
   ```sh
   # macOS / Linux
   cd ../backend
   cp .env.example .env
   ```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- USAGE EXAMPLES -->
## Usage

### Mode A: Running Flutter (Offline Mock Mode)

By default (`USE_MOCK_API=true`), the mobile app launches at `/splash` against the built-in **Mock API Harness** (`mobile/lib/core/network/`), allowing all **76 screens** to run end-to-end without Docker or Spring Boot:

* **Launch on Android (primary target)**:
  ```sh
  cd mobile
  flutter run -d android
  ```
* **Mock OTP Verification Test Codes**:
  * Enter any supported `.edu.vn` email and Student ID (`MSSV >= 5` chars).
  * Use `123456` for a valid OTP, `000000` to trigger the expired OTP state, or submit invalid codes 5 times to test the `15:00` OTP lockout sheet (`02-12`).
* **Debug-Only Component & Motion Lab (`/dev/components`)**:
  * Available in debug builds (`kDebugMode`) to inspect shared components in Light & Dark modes, test **Apple-Spring** physics, toggle `Reduce Motion` and `Glass Blur (PERF-05)`, and inject simulated faults (`Offline`, `401 Session Expired`, `403 Unverified Gate`, `15s Upload Timeout`, `OTP Lockout`).
* **Offline-First Assets**:
  * All `5` weights of `Plus Jakarta Sans` (`400`–`800`), `2` vector brand logos, and `144` SVG icons are bundled locally inside `mobile/assets/`.

### Mode B: Running Full Hybrid LAB (Docker + Spring Boot + Flutter)

To test the **6 core repositories** (`Splash`, `Auth + MinIO ID Card`, `Discovery`, `Book Detail`, `Listing Wizard + MinIO`, `Storefront & Profile`) against live **PostgreSQL 16** + **MinIO** + **Spring Boot 3.4.3** while keeping the `4` out-of-LAB modules (`safe_chat`, `handover`, `safety`, `settings_notifications`) seamlessly on Mock:

1. **Configure `backend/.env`**:
   * If testing on an **Android Emulator**, update `MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` in `backend/.env` so SigV4 presigned PUT URLs match the emulator's host alias (`10.0.2.2:9000`). Keep `http://localhost:9000` for Swagger / Web / Desktop.
   * If Windows already has a local PostgreSQL occupying port `5432`, set `POSTGRES_PORT=5433` in `backend/.env`.
2. **Start Docker infrastructure (2 containers: PostgreSQL 16 & Chainguard MinIO)**:
   ```sh
   cd backend
   docker compose up -d
   ```
3. **Boot Spring Boot (`lab` profile)**:
   ```powershell
   # Windows PowerShell
   .\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"
   ```
   ```sh
   # macOS / Linux
   ./mvnw spring-boot:run -Dspring-boot.run.profiles=lab
   ```
   * **Swagger UI**: `http://localhost:8080/swagger-ui.html`
   * **Health Check**: `http://localhost:8080/api/v1/health`
   * **MinIO Console**: `http://localhost:9001` (default credentials in `backend/.env.example`)
   * **Seeded LAB Student Accounts** (`DataSeeder`):
     * `minhanh@hcmut.edu.vn` / MSSV `2210482` *(verified)*
     * `quochuy@hcmut.edu.vn` / MSSV `2110889` *(verified)*
     * `baongoc@hcmut.edu.vn` / MSSV `2310114` *(unverified — tests `403` Gate & ID Card flow)*
   * **OTP in LAB profile**: When requesting OTP, Spring Boot logs the 6-digit code in the terminal and returns `devOtpCode` in JSON. To review pending ID Card uploads manually via API, use `GET /api/v1/dev/verification/id-card/pending` & `POST /api/v1/dev/verification/id-card/{id}/decision`.
4. **Launch Flutter in Hybrid Mode (`USE_MOCK_API=false`)**:
   ```sh
   cd mobile
   # Android Emulator
   flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080

   # Chrome / Windows / macOS Desktop (use localhost)
   flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://localhost:8080
   ```
   _You can also test backend endpoints directly from your IDE using the 7 smoke files in `backend/http/` (`phase1-smoke.http` .. `phase7-storefront-profile.http`). For complete Vietnamese backend setup details, see [`backend/README.md`](backend/README.md)._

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

### Running Static Analysis & Test Suites

1. **Backend Integration Suite** (runs on H2 PostgreSQL compatibility mode — no Docker required):
   ```powershell
   # Windows PowerShell
   cd backend
   .\mvnw.cmd test
   ```
   ```sh
   # macOS / Linux
   cd backend
   ./mvnw test
   ```
   Expected output: `Tests run: 36, Failures: 0, Errors: 0, Skipped: 0` across `9` test classes (`Phase0To5AuditRegressionTest`, `Phase1CatalogAndErrorTest`, `Phase2AuthOtpJwtTest`, `Phase2OtpCooldownRegressionTest`, `Phase3IdCardVerificationTest`, `Phase4DiscoverySearchTest`, `Phase5BookDetailFavoriteTest`, `Phase6ListingWizardMinioTest`, `Phase7StorefrontProfileTest`).

2. **Flutter Static Analysis & Test Suite**:
   ```sh
   cd mobile
   flutter analyze
   flutter test
   ```
   Expected output: `No issues found!` and `191/191` tests passing across `17` test files (covering WCAG 2.2 AA Light/Dark contrast, `>= 48 × 48 dp` touch targets, `TextScaler 1.5×–2.0×`, `Dio` single-flight `401` refresh + error mapping, DTO parsing & Hybrid repository switching, and all 11 feature clusters).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ROADMAP -->
## Roadmap

### Completed Milestones

- [x] **UniBook UI Design System v2.0 & 76-Screen UI Kit** — Light/Dark tokens (`152` HTML files), `Plus Jakarta Sans` + `tabular-nums`, **144 SVG icons**, and interactive gallery
- [x] **Flutter Mobile App (`76/76` Screens, Clusters 1–11)** — Reusable 5-layer widget kit, Apple-Spring physics, `10` production modules, and `MockEnvironmentConfig` fault harness
- [x] **Backend LAB Phase 0 (`docs/backend/`)** — Technical architecture (`ADR-0002`), unified API error schema, and 9 independent phase specs
- [x] **Backend LAB Phase 1 (`backend/`)** — 2-container Docker Compose (`postgres:16-alpine` + `cgr.dev/chainguard/minio:latest`), Spring Boot `3.4.3` skeleton, Swagger UI, MinIO bucket bootstrap, and `DataSeeder`
- [x] **Backend LAB Phase 2** — `.edu.vn` OTP 6-digit auth, `429` (`15:00`) lockout, stateless JWT (`Access` + `Refresh`), preferences, and device session management
- [x] **Backend LAB Phase 3** — Private MinIO Presigned PUT + fallback Student ID Card verification (`PENDING_24H`/`APPROVED`/`REJECTED`), `403` Gate, and `DevLabController`
- [x] **Backend LAB Phase 4** — Campus Explore Feed, dynamic `JpaSpecificationExecutor` Search + Confirm-by-preview counts, Next-Semester Auto-Match & course alerts
- [x] **Backend LAB Phase 5** — Transparent Book Detail, Highlight pages, `404`/Sold course alternatives, and race-safe two-way Favorites (`Optimistic UI`)
- [x] **Backend LAB Phase 6** — Public MinIO Presigned PUT (`unibook-public`), course price guide, and verified 2-step listing creation/editing (`Sell`/`Swap`/`Freebie`)
- [x] **Backend LAB Phase 7** — 4-tab Storefront (`ACTIVE`/`HIDDEN`/`SOLD`/30-day `TRASH` with `409` active-deal guard & permanent MinIO object cleanup) + Profile & Reviews
- [x] **Flutter Hybrid Phase 8 (`Core Dio + Splash, Auth, Discovery`)** — `ApiConfig`, `TokenStorage` (`flutter_secure_storage`), `ApiClient` (single-flight `401` refresh + `4xx`/timeout error mapper), `RemoteSessionBootstrapRepository`, `RemoteAuthRepository`, `RemoteDiscoveryRepository`
- [x] **Flutter Hybrid Phase 9 (`BookDetail, ListingWizard + MinIO, Storefront/Profile`)** — `RemoteBookDetailRepository`, `RemoteListingWizardRepository` (upload progress `%`, `CancelToken`, `15s` timeout), `RemoteProfileStorefrontRepository`, DTO parsing + Hybrid switch tests (`191/191` Flutter + `36/36` Backend)

### Future Scale-Out & Production Enhancements

- [ ] Multi-replica edge architecture with Cloudflare Pingora LB, `pg_trgm` accent-insensitive full-text search, and PostgreSQL `LISTEN/NOTIFY`
- [ ] Real-time STOMP `/ws` Chat Server, Drift SQLite offline persistence, and Python OpenCV/EasyOCR anti-scam VietQR & Student ID card automation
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
[spring-status-shield]: https://img.shields.io/badge/Spring_Boot-3.4.3-6DB33F?style=for-the-badge&logo=springboot&logoColor=white
[screens-shield]: https://img.shields.io/badge/Screens-76%2F76%20Light%20%26%20Dark-596CAD?style=for-the-badge
[tests-shield]: https://img.shields.io/badge/Tests-191_Flutter_%2B_36_Backend-194D33?style=for-the-badge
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
[Dio-badge]: https://img.shields.io/badge/Dio_HTTP-00599C?style=for-the-badge&logo=dart&logoColor=white
[Dio-url]: https://pub.dev/packages/dio
[HTML5-badge]: https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&logo=html5&logoColor=white
[HTML5-url]: https://developer.mozilla.org/en-US/docs/Web/HTML
[Tailwind-badge]: https://img.shields.io/badge/Tailwind_CSS-06B6D4?style=for-the-badge&logo=tailwindcss&logoColor=white
[Tailwind-url]: https://tailwindcss.com/
[SpringBoot-badge]: https://img.shields.io/badge/Spring_Boot_3.4.3-6DB33F?style=for-the-badge&logo=springboot&logoColor=white
[SpringBoot-url]: https://spring.io/projects/spring-boot
[Java-badge]: https://img.shields.io/badge/Java_21_LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white
[Java-url]: https://openjdk.org/projects/jdk/21/
[Postgres-badge]: https://img.shields.io/badge/PostgreSQL_16-4169E1?style=for-the-badge&logo=postgresql&logoColor=white
[Postgres-url]: https://www.postgresql.org/
[Minio-badge]: https://img.shields.io/badge/MinIO_S3-C72E49?style=for-the-badge&logo=minio&logoColor=white
[Minio-url]: https://min.io/
[Docker-badge]: https://img.shields.io/badge/Docker_Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white
[Docker-url]: https://www.docker.com/
