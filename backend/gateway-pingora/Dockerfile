# syntax=docker/dockerfile:1.7
FROM rust:1-bookworm AS builder
WORKDIR /build

RUN apt-get update \
    && apt-get install -y --no-install-recommends cmake pkg-config libssl-dev clang g++ \
    && rm -rf /var/lib/apt/lists/*

COPY Cargo.toml ./
COPY src ./src

# Run unit tests as part of image verification, then build release binary.
RUN cargo test --locked 2>/dev/null || cargo test
RUN cargo build --release

FROM debian:bookworm-slim AS runtime
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl libssl3 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system gateway && useradd --system --gid gateway gateway

WORKDIR /app
COPY --from=builder /build/target/release/unibook-gateway-pingora /app/unibook-gateway-pingora
USER gateway

EXPOSE 8080 8443
CMD ["/app/unibook-gateway-pingora"]
