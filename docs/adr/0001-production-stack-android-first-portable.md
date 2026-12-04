---
status: accepted (Flutter Android-first portable strategy remains active; Backend stack superseded for LAB by ADR-0002)
---

# Production Stack: Flutter (Android-First, Portable) + Spring Boot Modular Monolith + PostgreSQL/Redis/MinIO

> [!NOTE]
> **LAB Scope Update (2026-12-03):** The **Flutter Android-first portable strategy** below remains **active**. For the UniBook Backend LAB implementation, the Backend and offline-infra decisions in this ADR are **superseded** by [ADR-0002: UniBook Backend LAB Architecture](./0002-backend-lab-spring-postgres-minio.md) (Spring Boot `3.4.3` / Java `21` Maven Layered Monolith, `postgres:16-alpine` + `cgr.dev/chainguard/minio:latest` 2-container Docker Compose, JPA `ddl-auto=update` + `DataSeeder`, H2 integration tests, and Flutter Hybrid Mode using `Dio` + `flutter_secure_storage` for the 6 core repositories without Drift, Redis, Flyway, Nginx/Pingora, or WebSocket/STOMP).

We adopt **Flutter (Riverpod, Drift, Dio, go_router, flutter_svg)** delivering **Android-first** without Android hardcoding, paired with a **Spring Boot Modular Monolith (PostgreSQL + Flyway, Redis, MinIO/S3, WebSocket/STOMP, FCM, SMTP)** behind **Nginx** and **Docker Compose**.

## Considered Options

- **Option 1 (Accepted):** Flutter mobile-first (Android primary target via portable adapters & `MediaQuery`/`SafeArea`) + Spring Boot Modular Monolith + PostgreSQL + Redis + MinIO/S3 + WebSocket/STOMP + Flyway.
- **Option 2 (Rejected):** Bare REST-only stateless JWT + PostgreSQL-only without Redis/MinIO/WebSocket — cannot enforce immediate "sign out all devices" (`08-05`), real-time Safe Chat / Anti-Scam (`06-03`), OTP lockout (`02-12`), or safe off-DB media/private ID storage (`02-06`, `06-15`).
- **Option 3 (Rejected):** Microservices from day one — excessive operational overhead for a campus textbook exchange with strong single-DB ACID transaction needs (preventing double-selling/double-swapping).

## Consequences

- **Portability & Android-First:** Delivery, QA, and initial store/APK packaging prioritize Android (`48×48dp` touch targets, `PopScope` predictive-back integration with `FLOW-04/05`, FCM channels), while all OS specifics remain behind `Data / Platform` adapter interfaces and `SafeArea`/`MediaQuery` layout rules so iOS builds require zero core/UI rewrite.
- **Anti-Stuck & Rollback Support:** `Drift` + `Dio` interceptors enforce offline drafts, `15s` upload timeout fallback, `Idempotency-Key`, and in-place `401` re-auth (`02-12`); `Flyway` expand-and-contract migrations preserve backward compatibility across server rollbacks (`RB-11`).
