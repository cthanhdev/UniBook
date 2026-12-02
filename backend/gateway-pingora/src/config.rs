use std::env;

#[derive(Clone, Debug)]
pub struct GatewayConfig {
    pub http_bind: String,
    pub https_bind: String,
    pub tls_enabled: bool,
    pub tls_cert_path: String,
    pub tls_key_path: String,
    pub debug_headers: bool,
    pub upstreams: Vec<String>,
    pub rate_limit_otp_per_min: isize,
    pub rate_limit_upload_per_min: isize,
    pub rate_limit_general_per_min: isize,
    pub max_upload_bytes: usize,
    pub upload_timeout_seconds: u64,
}

impl GatewayConfig {
    pub fn from_env() -> Self {
        let upstreams_raw = env_or(
            "SPRING_UPSTREAMS",
            "spring-api-1:8081,spring-api-2:8082",
        );
        let upstreams = parse_upstreams(&upstreams_raw);
        let max_upload_mb: usize = env_parse("MAX_UPLOAD_MB", 15);

        Self {
            http_bind: env_or("GATEWAY_HTTP_BIND", "0.0.0.0:8080"),
            https_bind: env_or("GATEWAY_HTTPS_BIND", "0.0.0.0:8443"),
            tls_enabled: env_bool("GATEWAY_TLS_ENABLED", false),
            tls_cert_path: env_or("GATEWAY_TLS_CERT_PATH", "/certs/server.crt"),
            tls_key_path: env_or("GATEWAY_TLS_KEY_PATH", "/certs/server.key"),
            debug_headers: env_bool("GATEWAY_DEBUG_HEADERS", true),
            upstreams,
            rate_limit_otp_per_min: env_parse("RATE_LIMIT_OTP_PER_MIN", 10),
            rate_limit_upload_per_min: env_parse("RATE_LIMIT_UPLOAD_PER_MIN", 20),
            rate_limit_general_per_min: env_parse("RATE_LIMIT_GENERAL_PER_MIN", 120),
            max_upload_bytes: max_upload_mb.saturating_mul(1024 * 1024),
            upload_timeout_seconds: env_parse("UPLOAD_TIMEOUT_SECONDS", 15),
        }
    }
}

pub fn parse_upstreams(raw: &str) -> Vec<String> {
    let parsed: Vec<String> = raw
        .split(',')
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(ToString::to_string)
        .collect();
    if parsed.is_empty() {
        vec!["spring-api-1:8081".to_string()]
    } else {
        parsed
    }
}

fn env_or(key: &str, default: &str) -> String {
    env::var(key)
        .ok()
        .map(|v| v.trim().to_string())
        .filter(|v| !v.is_empty())
        .unwrap_or_else(|| default.to_string())
}

fn env_bool(key: &str, default: bool) -> bool {
    match env::var(key) {
        Ok(val) => matches!(val.trim().to_ascii_lowercase().as_str(), "1" | "true" | "yes"),
        Err(_) => default,
    }
}

fn env_parse<T: std::str::FromStr>(key: &str, default: T) -> T {
    env::var(key)
        .ok()
        .and_then(|v| v.trim().parse::<T>().ok())
        .unwrap_or(default)
}

#[cfg(test)]
mod tests {
    use super::parse_upstreams;

    #[test]
    fn parses_comma_separated_upstreams() {
        let list = parse_upstreams("spring-api-1:8081, spring-api-2:8082 , ");
        assert_eq!(list, vec!["spring-api-1:8081", "spring-api-2:8082"]);
    }

    #[test]
    fn falls_back_when_empty() {
        let list = parse_upstreams("   ");
        assert_eq!(list, vec!["spring-api-1:8081"]);
    }
}
