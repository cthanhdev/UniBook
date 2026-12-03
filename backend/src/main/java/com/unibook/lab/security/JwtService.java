package com.unibook.lab.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import java.util.UUID;
import javax.crypto.SecretKey;
import org.springframework.stereotype.Service;

/**
 * Issues and parses HS256 JWT access tokens containing userId, sessionId, email, and verified claims.
 */
@Service
public class JwtService {

    private static final String CLAIM_SESSION_ID = "sid";
    private static final String CLAIM_EMAIL = "email";
    private static final String CLAIM_VERIFIED = "verified";

    private final JwtProperties jwtProperties;
    private final SecretKey signingKey;

    public JwtService(JwtProperties jwtProperties) {
        this.jwtProperties = jwtProperties;
        String secret = jwtProperties.getSecret();
        if (secret == null || secret.getBytes(StandardCharsets.UTF_8).length < 32) {
            throw new IllegalStateException("unibook.jwt.secret must be at least 32 bytes for HS256");
        }
        this.signingKey = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
    }

    public String issueAccessToken(UUID userId, UUID sessionId, String email, boolean verified) {
        Instant now = Instant.now();
        Instant expiresAt = now.plus(jwtProperties.getAccessTokenMinutes(), ChronoUnit.MINUTES);
        return Jwts.builder()
                .subject(userId.toString())
                .claim(CLAIM_SESSION_ID, sessionId.toString())
                .claim(CLAIM_EMAIL, email)
                .claim(CLAIM_VERIFIED, verified)
                .issuedAt(Date.from(now))
                .expiration(Date.from(expiresAt))
                .signWith(signingKey, Jwts.SIG.HS256)
                .compact();
    }

    public AuthenticatedUser parseAccessToken(String token) {
        Claims claims = Jwts.parser()
                .verifyWith(signingKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();

        String subject = claims.getSubject();
        String sid = claims.get(CLAIM_SESSION_ID, String.class);
        String email = claims.get(CLAIM_EMAIL, String.class);
        Boolean verified = claims.get(CLAIM_VERIFIED, Boolean.class);

        if (subject == null || sid == null || email == null || verified == null) {
            throw new JwtException("Missing required JWT claims");
        }

        try {
            return new AuthenticatedUser(
                    UUID.fromString(subject),
                    UUID.fromString(sid),
                    email,
                    verified
            );
        } catch (IllegalArgumentException ex) {
            throw new JwtException("Invalid UUID claim in JWT", ex);
        }
    }
}
