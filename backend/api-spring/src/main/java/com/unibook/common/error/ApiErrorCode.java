package com.unibook.common.error;

import org.springframework.http.HttpStatus;

/**
 * Canonical error codes mapped 1-to-1 with Flutter's AppApiException hierarchy.
 */
public enum ApiErrorCode {
    SESSION_EXPIRED(HttpStatus.UNAUTHORIZED),
    UNVERIFIED_STUDENT(HttpStatus.FORBIDDEN),
    RESOURCE_NOT_FOUND(HttpStatus.NOT_FOUND),
    CONFLICT_STATE(HttpStatus.CONFLICT),
    VALIDATION_ERROR(HttpStatus.UNPROCESSABLE_ENTITY),
    RATE_LIMIT_LOCKED(HttpStatus.TOO_MANY_REQUESTS),
    INTERNAL_ERROR(HttpStatus.INTERNAL_SERVER_ERROR);

    private final HttpStatus status;

    ApiErrorCode(HttpStatus status) {
        this.status = status;
    }

    public HttpStatus status() {
        return status;
    }
}
