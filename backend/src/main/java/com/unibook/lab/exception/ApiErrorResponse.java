package com.unibook.lab.exception;

import java.time.Instant;
import java.util.Map;

/**
 * Unified JSON error envelope matching Flutter `AppApiException` contract.
 */
public record ApiErrorResponse(
        String code,
        String message,
        int status,
        Map<String, String> fieldErrors,
        Integer retryAfterSeconds,
        String resourceId,
        Instant timestamp
) {
    public static ApiErrorResponse of(
            String code,
            String message,
            int status,
            Map<String, String> fieldErrors,
            Integer retryAfterSeconds,
            String resourceId
    ) {
        return new ApiErrorResponse(
                code,
                message,
                status,
                fieldErrors,
                retryAfterSeconds,
                resourceId,
                Instant.now());
    }
}
