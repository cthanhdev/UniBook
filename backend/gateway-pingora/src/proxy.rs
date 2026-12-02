use async_trait::async_trait;
use log::{info, warn};
use pingora::http::ResponseHeader;
use pingora::lb::discovery::ServiceDiscovery;
use pingora::lb::selection::RoundRobin;
use pingora::lb::{Backend, LoadBalancer};
use pingora::prelude::*;
use serde_json::json;
use std::collections::{BTreeSet, HashMap};
use std::net::ToSocketAddrs;
use std::sync::Arc;
use std::time::Duration;
use uuid::Uuid;

use crate::config::GatewayConfig;
use crate::metrics::GatewayMetrics;
use crate::rate_limit::EdgeRateLimiter;

/// Dynamic DNS-backed ServiceDiscovery so Docker container restarts/IP changes
/// are picked up automatically by Pingora without restarting the gateway.
#[derive(Debug)]
pub struct DnsUpstreamDiscovery {
    pub host_ports: Vec<String>,
}

#[async_trait]
impl ServiceDiscovery for DnsUpstreamDiscovery {
    async fn discover(&self) -> Result<(BTreeSet<Backend>, HashMap<u64, bool>)> {
        let mut backends = BTreeSet::new();
        for target in &self.host_ports {
            match target.to_socket_addrs() {
                Ok(addrs) => {
                    for addr in addrs {
                        match Backend::new(&addr.to_string()) {
                            Ok(backend) => {
                                backends.insert(backend);
                            }
                            Err(err) => {
                                warn!("Invalid resolved address '{addr}': {err}");
                            }
                        }
                    }
                }
                Err(err) => {
                    warn!("Failed to resolve upstream '{target}': {err}");
                }
            }
        }
        Ok((backends, HashMap::new()))
    }
}

pub struct ProxyCtx {
    pub request_id: String,
    pub client_ip: String,
    pub is_ws: bool,
    pub is_upload: bool,
    pub can_retry: bool,
    pub retry_count: u8,
    pub selected_upstream: String,
}

pub struct UniBookProxy {
    pub config: Arc<GatewayConfig>,
    pub lb: Arc<LoadBalancer<RoundRobin>>,
    pub rate_limiter: Arc<EdgeRateLimiter>,
    pub metrics: Arc<GatewayMetrics>,
}

#[async_trait]
impl ProxyHttp for UniBookProxy {
    type CTX = ProxyCtx;

    fn new_ctx(&self) -> Self::CTX {
        ProxyCtx {
            request_id: String::new(),
            client_ip: String::new(),
            is_ws: false,
            is_upload: false,
            can_retry: false,
            retry_count: 0,
            selected_upstream: String::new(),
        }
    }

    async fn request_filter(&self, session: &mut Session, ctx: &mut Self::CTX) -> Result<bool> {
        self.metrics.inc_requests();

        let req = session.req_header();
        let path = req.uri.path().to_string();
        let method = req.method.as_str().to_string();

        ctx.request_id = req
            .headers
            .get("x-request-id")
            .and_then(|v| v.to_str().ok())
            .filter(|v| !v.trim().is_empty())
            .map(ToString::to_string)
            .unwrap_or_else(|| Uuid::new_v4().to_string());

        ctx.client_ip = session
            .client_addr()
            .map(|a| a.to_string())
            .unwrap_or_else(|| "unknown".to_string());
        // Strip port from SocketAddr display (e.g., 172.18.0.1:51234 -> 172.18.0.1)
        if let Some((ip_only, _)) = ctx.client_ip.rsplit_once(':') {
            ctx.client_ip = ip_only.to_string();
        }

        // Local gateway endpoints
        if path == "/gateway/health" {
            let payload = json!({
                "status": "UP",
                "service": "unibook-gateway-pingora",
                "upstreamsConfigured": self.config.upstreams.len(),
                "requestId": ctx.request_id
            })
            .to_string();
            write_json_response(session, 200, &ctx.request_id, &payload, None).await?;
            return Ok(true);
        }

        if path == "/gateway/metrics" {
            let body = self.metrics.render_prometheus();
            let mut header = ResponseHeader::build(200, None)?;
            header.insert_header("content-type", "text/plain; version=0.0.4; charset=utf-8")?;
            header.insert_header("x-request-id", &ctx.request_id)?;
            session.set_keepalive(None);
            session.write_response_header(Box::new(header), false).await?;
            session
                .write_response_body(Some(body.into_bytes().into()), true)
                .await?;
            return Ok(true);
        }

        // Never expose internal Python OCR routes externally
        if path.starts_with("/internal") {
            let payload = json!({
                "code": "RESOURCE_NOT_FOUND",
                "message": "Không tìm thấy tài nguyên yêu cầu.",
                "requestId": ctx.request_id
            })
            .to_string();
            write_json_response(session, 404, &ctx.request_id, &payload, None).await?;
            return Ok(true);
        }

        // Body size guardrail (MAX_UPLOAD_MB)
        if let Some(content_len) = req
            .headers
            .get("content-length")
            .and_then(|v| v.to_str().ok())
            .and_then(|v| v.parse::<usize>().ok())
        {
            if content_len > self.config.max_upload_bytes {
                let payload = json!({
                    "code": "VALIDATION_ERROR",
                    "message": "Dung lượng tệp vượt quá giới hạn cho phép.",
                    "requestId": ctx.request_id
                })
                .to_string();
                write_json_response(session, 413, &ctx.request_id, &payload, None).await?;
                return Ok(true);
            }
        }

        // Edge rate limiting via pingora-limits
        if let Err(limit) = self.rate_limiter.check(&ctx.client_ip, &path) {
            self.metrics.inc_rate_limited();
            let payload = json!({
                "code": "RATE_LIMIT_LOCKED",
                "message": "Bạn thao tác quá nhanh, vui lòng thử lại sau.",
                "retryAfterSeconds": 60,
                "limitPerMinute": limit,
                "requestId": ctx.request_id
            })
            .to_string();
            write_json_response(session, 429, &ctx.request_id, &payload, Some(60)).await?;
            return Ok(true);
        }

        let is_ws_upgrade = req
            .headers
            .get("upgrade")
            .and_then(|v| v.to_str().ok())
            .map(|v| v.eq_ignore_ascii_case("websocket"))
            .unwrap_or(false);
        ctx.is_ws = is_ws_upgrade || path.starts_with("/ws");
        if ctx.is_ws {
            self.metrics.inc_ws_upgrades();
        }

        ctx.is_upload = path.starts_with("/api/v1/media")
            || path.starts_with("/api/v1/verification/id-card");

        ctx.can_retry = matches!(method.as_str(), "GET" | "HEAD" | "OPTIONS")
            || req.headers.contains_key("idempotency-key");

        Ok(false)
    }

    async fn upstream_peer(
        &self,
        _session: &mut Session,
        ctx: &mut Self::CTX,
    ) -> Result<Box<HttpPeer>> {
        let upstream = self.lb.select(b"", 256).ok_or_else(|| {
            self.metrics.inc_upstream_errors();
            Error::explain(ErrorType::HTTPStatus(503), "No healthy Spring upstream")
        })?;

        ctx.selected_upstream = upstream.addr.to_string();
        let mut peer = HttpPeer::new(upstream.addr.clone(), false, String::new());
        peer.options.connection_timeout = Some(Duration::from_secs(3));
        if ctx.is_ws {
            peer.options.read_timeout = Some(Duration::from_secs(120));
            peer.options.write_timeout = Some(Duration::from_secs(120));
        } else if ctx.is_upload {
            let secs = self.config.upload_timeout_seconds;
            peer.options.read_timeout = Some(Duration::from_secs(secs));
            peer.options.write_timeout = Some(Duration::from_secs(secs));
        } else {
            peer.options.read_timeout = Some(Duration::from_secs(30));
            peer.options.write_timeout = Some(Duration::from_secs(15));
        }

        info!(
            "Routing [requestId={}, ws={}, upload={}] -> {}",
            ctx.request_id, ctx.is_ws, ctx.is_upload, ctx.selected_upstream
        );
        Ok(Box::new(peer))
    }

    fn fail_to_connect(
        &self,
        _session: &mut Session,
        _peer: &HttpPeer,
        ctx: &mut Self::CTX,
        mut e: Box<Error>,
    ) -> Box<Error> {
        self.metrics.inc_upstream_errors();
        if ctx.can_retry && ctx.retry_count < 2 {
            ctx.retry_count += 1;
            warn!(
                "Upstream connect failed ({}), retrying failover attempt #{} [requestId={}]",
                ctx.selected_upstream, ctx.retry_count, ctx.request_id
            );
            e.set_retry(true);
        }
        e
    }

    async fn upstream_request_filter(
        &self,
        _session: &mut Session,
        upstream_request: &mut RequestHeader,
        ctx: &mut Self::CTX,
    ) -> Result<()> {
        // Strip spoofed internal headers from external clients.
        let _ = upstream_request.remove_header("x-internal-secret");
        upstream_request.insert_header("x-request-id", &ctx.request_id)?;
        upstream_request.insert_header("x-forwarded-for", &ctx.client_ip)?;
        Ok(())
    }

    async fn response_filter(
        &self,
        _session: &mut Session,
        upstream_response: &mut ResponseHeader,
        ctx: &mut Self::CTX,
    ) -> Result<()> {
        upstream_response.insert_header("x-request-id", &ctx.request_id)?;
        upstream_response.insert_header("x-content-type-options", "nosniff")?;
        upstream_response.insert_header("x-frame-options", "DENY")?;
        if self.config.debug_headers {
            upstream_response.insert_header("x-gateway-proxy", "cloudflare-pingora")?;
            if !ctx.selected_upstream.is_empty() {
                upstream_response.insert_header("x-gateway-upstream-addr", &ctx.selected_upstream)?;
            }
        }
        Ok(())
    }
}

async fn write_json_response(
    session: &mut Session,
    status: u16,
    request_id: &str,
    body: &str,
    retry_after: Option<u64>,
) -> Result<()> {
    let mut header = ResponseHeader::build(status, None)?;
    header.insert_header("content-type", "application/json; charset=utf-8")?;
    header.insert_header("x-request-id", request_id)?;
    header.insert_header("x-content-type-options", "nosniff")?;
    if let Some(secs) = retry_after {
        header.insert_header("retry-after", secs.to_string())?;
    }
    session.set_keepalive(None);
    session.write_response_header(Box::new(header), false).await?;
    session
        .write_response_body(Some(body.as_bytes().to_vec().into()), true)
        .await?;
    Ok(())
}
