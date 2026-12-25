<div align="center">
  <img src="assets/brand/unibook-logo.png" alt="UniBook Logo" width="88" height="88" />
  <h1>UniBook — Campus Exchange</h1>
  <p>
    A student-verified university textbook exchange platform for buying, 1–1 swapping, and gifting textbooks with full condition transparency, next-semester course matching, and real-time anti-scam protection.
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50+-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50+" />
    <img src="https://img.shields.io/badge/Spring_Boot-3.4.3-6DB33F?style=flat-square&logo=springboot&logoColor=white" alt="Spring Boot 3.4.3" />
    <img src="https://img.shields.io/badge/Java-21_LTS-ED8B00?style=flat-square&logo=openjdk&logoColor=white" alt="Java 21 LTS" />
    <img src="https://img.shields.io/badge/Tests-191_Flutter_%2B_36_Backend-194D33?style=flat-square" alt="Tests: 191 Flutter + 36 Backend" />
    <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="License: MIT" />
  </p>

  <p>
    <a href="#quick-start--installation">Quick Start</a> &middot;
    <a href="#system-architecture">Architecture</a> &middot;
    <a href="backend/README.md">Backend Guide</a> &middot;
    <a href="mobile/README.md">Mobile Guide</a> &middot;
    <a href="assets/docs/README.md">UI Design Kit</a>
  </p>
</div>

---

## Overview

Generic social media groups make campus textbook trading risky: unverified sellers, vague condition claims ("99% new" with heavily highlighted pages), mismatched course editions, and upfront deposit scams.

**UniBook** addresses this with a campus-scoped, student-verified mobile marketplace:

- **Verified Campus Trust**: Authentication via university `.edu.vn` email + Student ID (MSSV) + 6-digit OTP (`5m` TTL, `15:00` lockout after 5 failed attempts), with a fallback front-of-Student-ID-card upload flow (PII masking, `24h` review).
- **Radical Textbook Transparency**: Every listing requires an official Course Code (e.g., `CO2003`, `MT1005`), quantitative Condition Percentage (`tabular-nums`), real photos, a dark anti-glare **Highlight Page Inspector** (`1.5×`–`2.5×` zoom), and Bundled Freebie tags.
- **Next-Semester Auto-Match**: Students select upcoming Course Codes immediately after verification to surface relevant textbooks instead of scrolling a generic feed.
- **Safe Chat, Anti-Scam & Handover**: Book-pinned chat detects bank account numbers and VietQR deposit demands in real time (Level 3 alert + report/block) and supports **Campus Meetup** (`2 km` radius landmarks) or **Co-Inspection COD** (`0đ` upfront deposit).

### Project Status

| Workstream | Status | Summary |
| :--- | :---: | :--- |
| **Flutter Mobile App (`mobile/`)** | `Completed (Mock + Hybrid)` | 76/76 screens across 10 feature modules (`6` Hybrid `Remote*Repository` via `Dio` + `flutter_secure_storage`, `4` Mock-only modules), Apple-Spring motion, `0` analyzer issues, `191/191` tests passing (`17` files). |
| **Spring Boot Backend LAB (`backend/`)** | `Completed (Phases 1–7)` | Spring Boot `3.4.3` (Java `21`), 2-container Docker stack (PostgreSQL 16 + Chainguard MinIO), JWT Access/Refresh, `.edu.vn` OTP, MinIO Presigned URLs, `36` REST endpoints across `9` controllers, `36/36` tests passing (`9` classes). |
| **UI Design Kit v2.0 (`assets/`)** | `Completed` | 76 independent screens (`152` HTML files: Light & Dark, `390 × 844 px`), `144` Apple-HIG SVG icons (`138` UI + `6` Semantic), and an interactive gallery. |

### Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Mobile (`mobile/`)** | Flutter `3.50+`, Dart `^3.14.0`, Riverpod, GoRouter, Dio, `flutter_secure_storage` |
| **Backend LAB (`backend/`)** | Spring Boot `3.4.3`, Java `21 LTS`, Spring Security (JWT HS256), Spring Data JPA, OpenAPI / Swagger UI |
| **Infrastructure (`backend/`)** | Docker Compose, PostgreSQL `16` (`postgres:16-alpine`), MinIO S3 (`cgr.dev/chainguard/minio:latest`) |
| **UI Design Kit (`assets/`)** | Offline HTML5, Tailwind CSS, Plus Jakarta Sans (bundled TTF), Apple-HIG SVG icon set |

---

## Prerequisites

Install only what you need for your target run mode:

- **Flutter SDK `3.50+`** (Dart SDK `^3.14.0`) — [Install Flutter](https://docs.flutter.dev/get-started/install)
  ```sh
  flutter --version
  flutter doctor
  ```
- **Target Device / Emulator**: Android Emulator or physical Android device (recommended — Android-first), or Chrome/Desktop for portable preview.
- **Java `21 LTS`** *(required only for `backend/` — Maven Wrapper `mvnw`/`mvnw.cmd` is included, so standalone Maven is not needed)*.
- **Docker Desktop / Docker Engine** *(required only for **Mode B** Full-Stack Hybrid LAB to run PostgreSQL 16 & MinIO)*.

---

## Quick Start & Installation

### Step 1 — Clone & Install Mobile Dependencies

```sh
git clone https://github.com/cthanhdev/UniBook.git
cd UniBook/mobile
flutter pub get
```

From here, choose **Mode A** (fastest, no backend required) or **Mode B** (full local stack).

---

### Mode A — Mobile App Only (Offline Mock Mode)

By default (`USE_MOCK_API=true`), the app boots at `/splash` against the built-in **Mock API Harness** (`mobile/lib/core/network/`). All **76 screens** work end-to-end without Docker or Spring Boot.

```sh
cd mobile
flutter run -d android
```

*(You can also target `-d chrome`, `-d windows`, or `-d macos` for quick desktop preview.)*

- **Mock OTP test codes**:
  - `123456` — valid OTP
  - `000000` — expired OTP state
  - Any invalid code `5` times — triggers the `15:00` OTP lockout sheet
- **Debug Component & Motion Lab**: In debug builds (`kDebugMode`), open `/dev/components` to inspect shared components in Light/Dark modes, toggle `Reduce Motion` and `Glass Blur (PERF-05)`, and inject simulated faults (`Offline`, `401`, `403`, `15s` upload timeout, `OTP Lockout`).
- **Offline assets**: All `5` weights of `Plus Jakarta Sans` (`400`–`800`), `2` vector brand logos, and `144` SVG icons are bundled under `mobile/assets/`.

---

### Mode B — Full-Stack Hybrid LAB (Docker + Spring Boot + Flutter)

Connects the **6 core domains** (`splash`, `auth`, `discovery`, `book_detail`, `listing_wizard`, `profile_storefront`) to live **Spring Boot 3.4.3 + PostgreSQL 16 + MinIO** while keeping the remaining `4` out-of-LAB domains (`safe_chat`, `handover`, `safety`, `settings_notifications`) seamlessly on Mock repositories.

#### 1. Create `backend/.env`

**Windows (PowerShell):**
```powershell
cd backend
Copy-Item .env.example .env
```

**macOS / Linux:**
```sh
cd backend
cp .env.example .env
```

Key variables in `backend/.env`:

| Variable | Default (`.env.example`) | Notes |
| :--- | :--- | :--- |
| `SERVER_PORT` | `8080` | Spring Boot HTTP API port |
| `POSTGRES_PORT` | `5432` | Change to `5433` if a local PostgreSQL already uses `5432` |
| `MINIO_INTERNAL_ENDPOINT` | `http://localhost:9000` | Internal endpoint used by Spring Boot to check/create buckets |
| `MINIO_PUBLIC_ENDPOINT` | `http://localhost:9000` | **Android Emulator**: set to `http://10.0.2.2:9000` so AWS SigV4 presigned PUT URLs match the emulator host alias. Keep `http://localhost:9000` for Swagger / Web / Desktop. |
| `OTP_RESEND_COOLDOWN_SECONDS` | `119` | Cooldown between OTP resend requests (`0` only for automated tests) |
| `JWT_SECRET` | Dev secret (`>= 32` bytes) | Replace with a strong secret outside local LAB usage |

#### 2. Start Docker Infrastructure (PostgreSQL 16 & MinIO)

```sh
cd backend
docker compose up -d
```

#### 3. Start Spring Boot (`lab` profile)

**Windows (PowerShell):**
```powershell
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=lab"
```

**macOS / Linux:**
```sh
./mvnw spring-boot:run -Dspring-boot.run.profiles=lab
```

#### 4. Verify Local Services & Seeded Accounts

| Service | URL |
| :--- | :--- |
| **Swagger UI** | `http://localhost:8080/swagger-ui.html` |
| **Health Check** | `http://localhost:8080/api/v1/health` |
| **MinIO Console** | `http://localhost:9001` *(credentials in `backend/.env.example`; buckets `unibook-public` & `unibook-private` are auto-created on startup)* |

`DataSeeder` loads idempotent sample data on startup:

- `minhanh@hcmut.edu.vn` / MSSV `2210482` — *verified* (with active listings, favorites, reviews, and `MT1005` `hasActiveDeal=true` for `409` testing)
- `quochuy@hcmut.edu.vn` / MSSV `2110889` — *verified*
- `baongoc@hcmut.edu.vn` / MSSV `2310114` — *unverified* (for testing the `403` action gate & ID card upload flow)

In the `lab` profile:
- `POST /api/v1/auth/otp/request` logs the 6-digit OTP to the backend terminal and returns `devOtpCode` in the JSON response.
- Pending ID card uploads can be reviewed via `GET /api/v1/dev/verification/id-card/pending` and `POST /api/v1/dev/verification/id-card/{submissionId}/decision`.
- Ready-to-run IDE smoke tests live in `backend/http/` (`phase1-smoke.http` .. `phase7-storefront-profile.http`).

#### 5. Launch Flutter Connected to the Real Backend

```sh
cd mobile

# Android Emulator
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Chrome / Windows / macOS Desktop
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://localhost:8080
```

Configuration defaults are centralized in `mobile/lib/core/network/api_config.dart`.

---

### Troubleshooting

| Issue | Solution |
| :--- | :--- |
| **Port `5432` already in use** | Set `POSTGRES_PORT=5433` in `backend/.env`, then re-run `docker compose up -d` and restart Spring Boot. |
| **Image upload fails on Android Emulator (SigV4 mismatch)** | Set `MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000` in `backend/.env` and restart Spring Boot so presigned URLs are signed for the emulator host alias. |
| **`./mvnw: Permission denied` (macOS / Linux)** | Run `chmod +x backend/mvnw` once, then re-run `./mvnw`. |

---

## Testing & Verification

### Backend Integration Suite (no Docker required)

Runs on H2 in PostgreSQL compatibility mode:

```powershell
# Windows (PowerShell)
cd backend
.\mvnw.cmd test
```

```sh
# macOS / Linux
cd backend
./mvnw test
```

Expected: `Tests run: 36, Failures: 0, Errors: 0, Skipped: 0` across `9` test classes.

### Mobile Static Analysis & Test Suite

```sh
cd mobile
flutter analyze
flutter test
```

Expected: `No issues found!` and `191/191` tests passing across `17` test files (WCAG 2.2 AA Light/Dark contrast, `>= 48 × 48 dp` touch targets, `TextScaler 1.5×–2.0×`, `Dio` single-flight `401` refresh & error mapping, DTO parsing, Hybrid switching, and all 11 feature clusters).

---

## System Architecture

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile App (mobile/)"]
        Remote["6 Remote*Repositories (Dio + SecureStorage)\nsplash • auth • discovery • book_detail • listing_wizard • profile_storefront"]
        Mock["4 Mock*Repositories (Offline Harness)\nsafe_chat • handover • safety • settings_notifications"]
    end

    subgraph Backend["Spring Boot 3.4.3 Backend LAB (backend/ :8080)"]
        Security["SecurityConfig + JwtAuthenticationFilter\n(Access 30m / Refresh 7d)"]
        Api["9 REST Controllers + Swagger UI\nGlobalExceptionHandler (401/403/404/409/422/429)"]
        Services["Catalog • Auth/OTP • Verification • Discovery\nBookDetail • ListingManage • Profile • Media • DevLab"]
        Security --> Api --> Services
    end

    subgraph Infra["Docker Compose (2 Containers)"]
        PG[("PostgreSQL 16 (:5432)\nJPA + Idempotent DataSeeder")]
        MinIO[("MinIO S3 (:9000 / Console :9001)\nunibook-public & unibook-private")]
    end

    Remote -- "HTTP REST + Bearer JWT" --> Security
    Remote -- "Direct SigV4 Presigned PUT (15s timeout)" --> MinIO
    Services --> PG
    Services -- "Presign & Cleanup" --> MinIO
```

### 3-Tier Rollback & Anti-Stuck UX

| Risk Tier | Mechanism | Examples |
| :---: | :--- | :--- |
| **Tier 1 (Low)** | Optimistic UI (`< 100ms`) + `8s` Undo Snackbar (auto-rollback on error) | Favorites toggle, hiding a listing, updating next-semester courses, switching campus (`CS1`/`CS2`), clearing filters, marking notifications read. |
| **Tier 2 (Medium)** | 30-day Soft-Delete Trash & automatic state rollback | Deleting a listing moves it to 30-day Trash (`409` blocked if an active handover exists); cancelling a Swap/Meetup/pre-pickup COD restores `ACTIVE`; 1-tap reopen from Sold. |
| **Tier 3 (High / Irreversible)** | Friction confirmation modal (explicit checklist / typed input) | Confirming final handover/payment, rejecting Co-Inspection COD with evidence photos, permanent delete (type Course Code), account deletion (type MSSV + `14`-day grace period). |

---

## Repository Structure

```text
UniBook/
├── assets/                          # UI Design Kit v2.0 (100% offline-ready)
│   ├── index.html                   # Interactive gallery (Light / Dark / 2-up)
│   ├── brand/                       # Master vector logos (Light & Dark SVG + PNG)
│   ├── docs/                        # DESIGN-SYSTEM.md & 76-screen README.md catalog
│   ├── icons/                       # 138 UI SVG + 6 Semantic SVG icons & gallery
│   └── screens/                     # 76 Light + 76 Dark HTML screens (01-*..08-*)
├── backend/                         # Spring Boot 3.4.3 Backend LAB (Phases 1–7)
│   ├── docker-compose.yml           # postgres:16-alpine & Chainguard MinIO
│   ├── .env.example                 # Copy to .env before running
│   ├── mvnw / mvnw.cmd              # Maven Wrapper
│   ├── http/                        # 7 smoke-test suites (phase1..phase7)
│   ├── src/main/java/com/unibook/lab/
│   │   ├── config/                  # CORS, MinIO bootstrap, OpenAPI config
│   │   ├── controller/              # 9 REST controllers
│   │   ├── entity/ & repository/    # 13 JPA entities & repositories
│   │   ├── security/                # Stateless JWT filter & SecurityConfig
│   │   ├── service/ & seed/         # Business logic, MinIO presign, DataSeeder
│   │   └── exception/               # Unified ApiErrorResponse
│   └── src/test/java/com/unibook/lab/ # 9 integration test classes (36/36 on H2)
├── mobile/                          # Flutter Mobile App (76/76 screens, Hybrid + Mock)
│   ├── assets/                      # Bundled SVG brand/icons & Plus Jakarta Sans TTF
│   ├── lib/
│   │   ├── app.dart                 # GoRouter & global Riverpod providers
│   │   ├── core/network/            # ApiConfig, TokenStorage, ApiClient, Mock Harness
│   │   └── features/                # 10 modules (6 Remote + 4 Mock) + debug dev/
│   └── test/                        # 17 test suites (191/191 passing)
└── docs/
    ├── adr/                         # Architecture Decision Records
    └── backend/                     # LAB-BACKEND-SPEC.md & phase-01..09 specs
```

---

## Documentation & Design Kit

| Resource | Path |
| :--- | :--- |
| **Backend LAB Setup (Vietnamese)** | [`backend/README.md`](backend/README.md) |
| **Mobile Hybrid Setup (Vietnamese)** | [`mobile/README.md`](mobile/README.md) |
| **Backend Technical Spec** | [`docs/backend/LAB-BACKEND-SPEC.md`](docs/backend/LAB-BACKEND-SPEC.md) |
| **Architecture Decision Records** | [`docs/adr/`](docs/adr/) |
| **Interactive 76-Screen Gallery** | [`assets/index.html`](assets/index.html) *(append `?embed=1` to any screen URL for frameless `390 × 844 px` Figma import)* |
| **144 SVG Icon Library** | [`assets/icons/index.html`](assets/icons/index.html) |
| **Complete 76-Screen Catalog** | [`assets/docs/README.md`](assets/docs/README.md) |
| **Design System v2.0** | [`assets/docs/DESIGN-SYSTEM.md`](assets/docs/DESIGN-SYSTEM.md) |

---

## Roadmap

### Completed

- [x] **UI Design System v2.0 & 76-Screen Kit** — Light/Dark tokens (`152` HTML files), `144` SVG icons, interactive gallery
- [x] **Flutter Mobile App (76/76 Screens)** — 5-layer widget kit, Apple-Spring physics, `10` modules, `MockEnvironmentConfig` fault harness
- [x] **Backend LAB (Phases 0–7)** — `ADR-0002`, 2-container Docker stack, Spring Boot `3.4.3`, OTP + JWT, private/public MinIO Presigned PUT, Discovery/Search, Book Detail, 2-step Listing Wizard, 4-tab Storefront & Profile
- [x] **Flutter Hybrid Integration (Phases 8–9)** — `Dio` + `flutter_secure_storage`, single-flight `401` refresh, `6` `Remote*Repository` implementations, upload progress `%`, `CancelToken`, `15s` timeout (`191/191` Flutter + `36/36` Backend tests)

### Planned

- [ ] Multi-replica edge architecture (Cloudflare Pingora LB, `pg_trgm` accent-insensitive search, PostgreSQL `LISTEN/NOTIFY`)
- [ ] Real-time STOMP `/ws` Chat Server, Drift SQLite offline persistence, and Python OpenCV/EasyOCR anti-scam VietQR & Student ID automation
- [ ] Automated textbook cover OCR for Course Code & title suggestion
- [ ] Commercial shipping integrations (GHN, GHTK, ViettelPost) behind `CarrierAdapter`

---

## Contributing

1. Fork the repository and create a feature branch (`git checkout -b feature/your-feature`).
2. Respect project guardrails:
   - Use Light/Dark theme tokens in `mobile/lib/core/theme/` (avoid pure black `#000000`).
   - Format prices, `%` conditions, ratings, and countdowns with `tabular-nums`.
   - Maintain `>= 48 × 48 dp` touch targets and portable `SafeArea`/`MediaQuery` layouts.
   - Ensure `flutter analyze` reports `0` issues and `flutter test` / `./mvnw test` pass.
3. Commit your changes and open a Pull Request against `develop`.

---

## License & Contact

Distributed under the MIT License.

**Phi Cong Thanh** — [@cthanhdev](https://github.com/cthanhdev) — phicongthanh2007@gmail.com  
Repository: [https://github.com/cthanhdev/UniBook](https://github.com/cthanhdev/UniBook)
