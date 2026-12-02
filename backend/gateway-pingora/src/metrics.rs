use std::sync::atomic::{AtomicU64, Ordering};

#[derive(Default)]
pub struct GatewayMetrics {
    pub requests_total: AtomicU64,
    pub rate_limited_total: AtomicU64,
    pub upstream_errors_total: AtomicU64,
    pub websocket_upgrades_total: AtomicU64,
}

impl GatewayMetrics {
    pub fn inc_requests(&self) {
        self.requests_total.fetch_add(1, Ordering::Relaxed);
    }

    pub fn inc_rate_limited(&self) {
        self.rate_limited_total.fetch_add(1, Ordering::Relaxed);
    }

    pub fn inc_upstream_errors(&self) {
        self.upstream_errors_total.fetch_add(1, Ordering::Relaxed);
    }

    pub fn inc_ws_upgrades(&self) {
        self.websocket_upgrades_total.fetch_add(1, Ordering::Relaxed);
    }

    pub fn render_prometheus(&self) -> String {
        format!(
            concat!(
                "# HELP unibook_gateway_requests_total Total HTTP requests handled by Pingora\n",
                "# TYPE unibook_gateway_requests_total counter\n",
                "unibook_gateway_requests_total {}\n",
                "# HELP unibook_gateway_rate_limited_total Total requests rejected with HTTP 429\n",
                "# TYPE unibook_gateway_rate_limited_total counter\n",
                "unibook_gateway_rate_limited_total {}\n",
                "# HELP unibook_gateway_upstream_errors_total Total upstream connection failures\n",
                "# TYPE unibook_gateway_upstream_errors_total counter\n",
                "unibook_gateway_upstream_errors_total {}\n",
                "# HELP unibook_gateway_websocket_upgrades_total Total WebSocket /ws upgrade requests\n",
                "# TYPE unibook_gateway_websocket_upgrades_total counter\n",
                "unibook_gateway_websocket_upgrades_total {}\n"
            ),
            self.requests_total.load(Ordering::Relaxed),
            self.rate_limited_total.load(Ordering::Relaxed),
            self.upstream_errors_total.load(Ordering::Relaxed),
            self.websocket_upgrades_total.load(Ordering::Relaxed),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::GatewayMetrics;

    #[test]
    fn renders_prometheus_metrics() {
        let m = GatewayMetrics::default();
        m.inc_requests();
        m.inc_rate_limited();
        let text = m.render_prometheus();
        assert!(text.contains("unibook_gateway_requests_total 1"));
        assert!(text.contains("unibook_gateway_rate_limited_total 1"));
    }
}
