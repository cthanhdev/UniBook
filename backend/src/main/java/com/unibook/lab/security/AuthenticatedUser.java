package com.unibook.lab.security;

import java.util.UUID;

/**
 * Authenticated principal extracted from a verified JWT access token.
 */
public record AuthenticatedUser(
        UUID userId,
        UUID sessionId,
        String email,
        boolean verified
) {
}
