package com.unibook.common.error;

import java.util.Map;

/**
 * Domain exception carrying a canonical {@link ApiErrorCode} and optional field/retry metadata.
 */
public class ApiException extends RuntimeException {

    private final ApiErrorCode errorCode;
    private final Map<String, String> fieldErrors;
    private final Long retryAfterSeconds;

    public ApiException(ApiErrorCode errorCode, String message) {
        this(errorCode, message, null, null);
    }

    public ApiException(
            ApiErrorCode errorCode,
            String message,
            Map<String, String> fieldErrors,
            Long retryAfterSeconds) {
        super(message);
        this.errorCode = errorCode;
        this.fieldErrors = fieldErrors;
        this.retryAfterSeconds = retryAfterSeconds;
    }

    public ApiErrorCode getErrorCode() {
        return errorCode;
    }

    public Map<String, String> getFieldErrors() {
        return fieldErrors;
    }

    public Long getRetryAfterSeconds() {
        return retryAfterSeconds;
    }
}
