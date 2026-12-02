package com.unibook.common.error;

import com.fasterxml.jackson.annotation.JsonInclude;
import java.time.Instant;
import java.util.Map;

/**
 * Unified JSON error payload returned across Pingora and Spring Boot.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record ApiErrorResponse(
        String code,
        String message,
        Map<String, String> fieldErrors,
        Long retryAfterSeconds,
        String requestId,
        Instant timestamp
) {
}
