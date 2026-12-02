mod config;
mod metrics;
mod proxy;
mod rate_limit;

use log::info;
use pingora::lb::health_check::HttpHealthCheck;
use pingora::lb::selection::RoundRobin;
use pingora::lb::{Backends, LoadBalancer};
use pingora::prelude::*;
use pingora::server::configuration::Opt;
use pingora::server::Server;
use pingora::services::background::background_service;
use std::sync::Arc;
use std::time::Duration;

use crate::config::GatewayConfig;
use crate::metrics::GatewayMetrics;
use crate::proxy::{DnsUpstreamDiscovery, UniBookProxy};
use crate::rate_limit::EdgeRateLimiter;

fn main() {
    if std::env::var("RUST_LOG").is_err() {
        std::env::set_var("RUST_LOG", "info");
    }
    env_logger::init();

    let config = Arc::new(GatewayConfig::from_env());
    info!(
        "Starting UniBook Pingora Edge Gateway on {} (upstreams={:?}, tls={})",
        config.http_bind, config.upstreams, config.tls_enabled
    );

    let mut server = Server::new(Some(Opt::default())).expect("failed to initialize Pingora server");
    server.bootstrap();

    // Dynamic DNS service discovery + RoundRobin LoadBalancer
    let discovery = DnsUpstreamDiscovery {
        host_ports: config.upstreams.clone(),
    };
    let backends = Backends::new(Box::new(discovery));
    let mut lb = LoadBalancer::<RoundRobin>::from_backends(backends);

    // Active HTTP readiness health check every 5s (2 failures -> unhealthy, 1 pass -> healthy)
    let mut hc = HttpHealthCheck::new("spring-api", false);
    let mut hc_req = RequestHeader::build("GET", b"/actuator/health/readiness", None)
        .expect("valid health check request");
    hc_req
        .insert_header("Host", "spring-api")
        .expect("valid host header");
    hc.req = hc_req;
    hc.consecutive_success = 1;
    hc.consecutive_failure = 2;
    hc.peer_template.options.connection_timeout = Some(Duration::from_secs(2));
    hc.peer_template.options.read_timeout = Some(Duration::from_secs(2));

    lb.set_health_check(Box::new(hc));
    lb.health_check_frequency = Some(Duration::from_secs(5));
    lb.update_frequency = Some(Duration::from_secs(5));

    // Perform initial synchronous discovery/health pass before serving traffic
    let rt = tokio::runtime::Runtime::new().expect("temp tokio runtime");
    rt.block_on(async {
        let _ = lb.update().await;
        lb.backends().run_health_check(false).await;
    });
    drop(rt);

    let bg_lb = background_service("spring_lb_health_check", lb);
    let shared_lb = bg_lb.task();

    let rate_limiter = Arc::new(EdgeRateLimiter::new(
        config.rate_limit_otp_per_min,
        config.rate_limit_upload_per_min,
        config.rate_limit_general_per_min,
    ));
    let metrics = Arc::new(GatewayMetrics::default());

    let mut proxy_service = http_proxy_service(
        &server.configuration,
        UniBookProxy {
            config: Arc::clone(&config),
            lb: shared_lb,
            rate_limiter,
            metrics,
        },
    );

    proxy_service.add_tcp(&config.http_bind);
    if config.tls_enabled {
        proxy_service
            .add_tls(
                &config.https_bind,
                &config.tls_cert_path,
                &config.tls_key_path,
            )
            .expect("failed to configure Pingora TLS listener");
    }

    server.add_service(bg_lb);
    server.add_service(proxy_service);
    server.run_forever();
}
