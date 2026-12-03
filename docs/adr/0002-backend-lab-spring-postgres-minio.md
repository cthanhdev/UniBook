---
status: accepted
date: 2026-12-03
supersedes_for_lab: Backend & offline-infra sections of ADR-0001
related:
  - ./0001-production-stack-android-first-portable.md
  - ../backend/LAB-BACKEND-SPEC.md
  - ../api/FE-MOCK-TO-BE-CONTRACT.md
---

# ADR-0002: UniBook Backend LAB Architecture — Spring Boot 3.4 + PostgreSQL 16 + MinIO + Flutter Hybrid Mode

## Context

Following the clean reset on `2026-12-02` (removing the over-scoped Pingora/Python-OCR/multi-replica experiment), UniBook needs a pragmatic, contract-first, single-developer LAB backend architecture that:
1. Preserves 100% of the verified Flutter UI (`76/76` screens, `180/180` widget tests) without modifying screen/controller code.
2. Runs reliably on a single developer machine with minimal Docker containers and zero external paid services (no SMTP, FCM, or OCR cluster).
3. Integrates end-to-end with the core campus marketplace flows (Auth `.edu.vn` OTP + Student ID Card + `403` Gate, Discovery & Next-Semester Auto-Match, Book Detail & Favorites, 2-Step Listing Wizard + MinIO Presigned PUT, Storefront 4-Tab + 30-day Trash, and Profile/Reviews) across 10 small, verifiable phases (`Phase 0`–`Phase 9`, GitHub Issues `#31`–`#40`).

## Decision

We adopt a **Spring Boot 3.4.3 Layered Monolith** paired with **2 Docker Compose containers (`postgres:16-alpine` + `cgr.dev/chainguard/minio:latest`)** and **Flutter Hybrid Mode**:

1. **Runtime, Build & Code Structure (`backend/`):**
   - **Spring Boot `3.4.3` on Java `21 LTS`** using **Maven Wrapper (`mvnw` / `mvnw.cmd`)**.
   - **Classic Layered Architecture** under `com.unibook.lab`: `config`, `security`, `exception`, `entity`, `repository`, `dto`, `service`, `controller`, and `seed`.
   - **Unified JSON Error Envelope (`GlobalExceptionHandler`)** mapping HTTP `401`, `403`, `404`, `409`, `422`, and `429` 1-to-1 to `AppApiException` in `mobile/lib/core/network/mock_exceptions.dart`.

2. **Persistence & Seeding:**
   - **1 container `postgres:16-alpine`** (`:5432`) for the `lab` profile.
   - **JPA `hibernate.ddl-auto=update`** combined with an idempotent Java **`DataSeeder`** matching Flutter's seed baseline (universities, campuses, courses, 3 sample students, 9 textbook listings with highlight pages, and 8 reviews).
   - **No Flyway, Redis, ShedLock, or `idempotency_keys` table** in LAB scope.

3. **Object Storage (`MinIO`):**
   - **1 container `cgr.dev/chainguard/minio:latest`** (`:9000` S3 API, `:9001` Console) with two buckets initialized at startup: `unibook-public` (public-read for listing covers/highlight photos) and `unibook-private` (private for Student ID cards).
   - **Endpoint Split in `.env`:** `MINIO_INTERNAL_ENDPOINT` (backend-to-MinIO) and `MINIO_PUBLIC_ENDPOINT` (`http://localhost:9000` for Swagger/Web or `http://10.0.2.2:9000` for Android Emulator) so SigV4 presigned PUT/GET URLs validate cleanly on direct client uploads (`15s` client upload timeout).

4. **Authentication, OTP, Student ID Verification & `403` Gate:**
   - **Stateless Access JWT (`30m`) + Opaque Refresh Token (`7d`)** stored in PostgreSQL `user_sessions` (enabling session listing and remote revocation).
   - **6-digit OTP stored in PostgreSQL `otp_challenges`**: logged on server and returned as `devOtpCode` in `lab` profile (no real SMTP). Enforces 5-attempt brute-force lockout (`15:00` -> `429 RATE_LIMIT_LOCKED`) and invalidates prior OTP sessions on resend/email switch (`RB-08`).
   - **Fallback Student ID Card (`02-06/10/11`):** 2-step private MinIO presigned PUT + `POST /api/v1/verification/id-card` (issues a `verified=false` JWT pair if the student is not yet OTP-logged-in so `02-10` and `403` Gate `02-13` work uniformly via Bearer JWT).
   - **Dev Swagger Approval Endpoint (`DevLabController`, active when `unibook.lab.dev-endpoints-enabled=true`):** Lists pending submissions with 5-minute presigned `previewUrl` and allows `APPROVED`/`REJECTED` decisions without a Web Admin UI or Python OCR service.

5. **Testing Strategy:**
   - **Spring Boot Test + H2 in-memory** (`application-test.yml`, `.\mvnw.cmd test`) for fast, Docker-free CI/local automated verification across `Phase 1`–`Phase 7`.
   - **Swagger UI (`/swagger-ui.html`) + `backend/http/*.http`** for manual contract checks (no Testcontainers).

6. **Flutter Hybrid Mode (`mobile/`):**
   - Add `dio` + `flutter_secure_storage` behind `ApiConfig.defaultUseMockApi` (`--dart-define=USE_MOCK_API=false`, default `true` so all `180+` existing Mock widget tests remain green).
   - **6 Core Repositories wired to Spring Boot + MinIO:** `splash`, `auth`, `discovery`, `book_detail`, `listing_wizard`, `profile_storefront`.
   - **4 Out-of-Scope Repositories kept on Mock:** `safe_chat`, `handover`, `safety`, `settings_notifications`.
   - **Explicitly Cut for LAB:** Pingora Rust LB, Nginx, multi-replica, Redis, Flyway, Python EasyOCR, WebSocket/STOMP, FCM, Drift SQLite offline persistence, and Testcontainers.

## Considered Options

- **Option 1 (Accepted):** Spring Boot 3.4.3 (Java 21) Maven Layered + 2 Docker containers (`postgres:16-alpine`, `cgr.dev/chainguard/minio:latest`) + H2 tests + Flutter Hybrid Mode (6 BE-backed repos, 4 Mock-only repos).
- **Option 2 (Rejected for LAB):** Full production 4-block architecture (Pingora Rust LB + multi-replica Spring + Flyway + PostgreSQL `LISTEN/NOTIFY` + Python EasyOCR + WebSocket/STOMP + Drift + Testcontainers) — too heavy for iterative single-developer LAB execution and delays E2E integration.

## Consequences

- **10-Phase Micro-Branch Discipline:** Work proceeds strictly one phase per branch from `develop` (`feat/be-lab-p0-docs` through `feat/be-lab-p9-flutter-hybrid-c2`, Issues `#31`–`#40`) with a Hard Stop Verification Gate after each phase.
- **Zero FE Regression Risk:** All existing Flutter UI pages, Riverpod controllers, and `Mock*Repository` implementations remain untouched; switching between Mock and Real BE happens strictly at `<feature>RepositoryProvider` via `useMockApi`.
- **Future Production Upgrade Path:** Moving from LAB to production later only requires introducing Flyway migrations, replacing `devOtpCode`/Dev Swagger endpoints with real SMTP + admin moderation, and swapping the 4 remaining Mock repositories (`safe_chat`, `handover`, `safety`, `settings_notifications`) without breaking the core 6-repo contracts.
