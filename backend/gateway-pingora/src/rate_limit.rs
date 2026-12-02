use pingora_limits::rate::Rate;
use std::time::Duration;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum RateTier {
    Exempt,
    Otp,
    Upload,
    General,
}

pub struct EdgeRateLimiter {
    otp_rate: Rate,
    upload_rate: Rate,
    general_rate: Rate,
    otp_limit: isize,
    upload_limit: isize,
    general_limit: isize,
}

impl EdgeRateLimiter {
    pub fn new(otp_limit: isize, upload_limit: isize, general_limit: isize) -> Self {
        let window = Duration::from_secs(60);
        Self {
            otp_rate: Rate::new(window),
            upload_rate: Rate::new(window),
            general_rate: Rate::new(window),
            otp_limit,
            upload_limit,
            general_limit,
        }
    }

    pub fn classify(path: &str) -> RateTier {
        if path.starts_with("/gateway/") || path.starts_with("/actuator/") {
            RateTier::Exempt
        } else if path.starts_with("/api/v1/auth/otp") {
            RateTier::Otp
        } else if path.starts_with("/api/v1/media")
            || path.starts_with("/api/v1/verification/id-card")
        {
            RateTier::Upload
        } else {
            RateTier::General
        }
    }

    /// Observes one request for `client_ip` on `path`.
    /// Returns `Some((observed, limit))` if allowed, or `Err(limit)` if rate limited.
    pub fn check(&self, client_ip: &str, path: &str) -> Result<Option<(isize, isize)>, isize> {
        let tier = Self::classify(path);
        match tier {
            RateTier::Exempt => Ok(None),
            RateTier::Otp => {
                let key = format!("otp:{client_ip}");
                let count = self.otp_rate.observe(&key, 1);
                if count > self.otp_limit {
                    Err(self.otp_limit)
                } else {
                    Ok(Some((count, self.otp_limit)))
                }
            }
            RateTier::Upload => {
                let key = format!("upload:{client_ip}");
                let count = self.upload_rate.observe(&key, 1);
                if count > self.upload_limit {
                    Err(self.upload_limit)
                } else {
                    Ok(Some((count, self.upload_limit)))
                }
            }
            RateTier::General => {
                let key = format!("gen:{client_ip}");
                let count = self.general_rate.observe(&key, 1);
                if count > self.general_limit {
                    Err(self.general_limit)
                } else {
                    Ok(Some((count, self.general_limit)))
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{EdgeRateLimiter, RateTier};

    #[test]
    fn classifies_paths_into_tiers() {
        assert_eq!(EdgeRateLimiter::classify("/gateway/health"), RateTier::Exempt);
        assert_eq!(
            EdgeRateLimiter::classify("/api/v1/auth/otp/request"),
            RateTier::Otp
        );
        assert_eq!(
            EdgeRateLimiter::classify("/api/v1/media/listings/presign"),
            RateTier::Upload
        );
        assert_eq!(
            EdgeRateLimiter::classify("/api/v1/system/ping"),
            RateTier::General
        );
    }

    #[test]
    fn enforces_otp_rate_limit_threshold() {
        let limiter = EdgeRateLimiter::new(3, 5, 10);
        assert!(limiter.check("10.0.0.1", "/api/v1/auth/otp/request").is_ok());
        assert!(limiter.check("10.0.0.1", "/api/v1/auth/otp/request").is_ok());
        assert!(limiter.check("10.0.0.1", "/api/v1/auth/otp/request").is_ok());
        let fourth = limiter.check("10.0.0.1", "/api/v1/auth/otp/request");
        assert_eq!(fourth, Err(3));
        // Different IP remains unaffected.
        assert!(limiter.check("10.0.0.2", "/api/v1/auth/otp/request").is_ok());
    }
}
