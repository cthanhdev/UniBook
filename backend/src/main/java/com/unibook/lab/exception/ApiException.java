package com.unibook.lab.exception;

import java.util.Map;
import org.springframework.http.HttpStatus;

/**
 * Application exception mapped 1-to-1 to Flutter `AppApiException` subclasses.
 */
public class ApiException extends RuntimeException {

    private final HttpStatus status;
    private final String code;
    private final Map<String, String> fieldErrors;
    private final Integer retryAfterSeconds;
    private final String resourceId;

    public ApiException(
            HttpStatus status,
            String code,
            String message,
            Map<String, String> fieldErrors,
            Integer retryAfterSeconds,
            String resourceId
    ) {
        super(message);
        this.status = status;
        this.code = code;
        this.fieldErrors = fieldErrors;
        this.retryAfterSeconds = retryAfterSeconds;
        this.resourceId = resourceId;
    }

    public HttpStatus getStatus() {
        return status;
    }

    public String getCode() {
        return code;
    }

    public Map<String, String> getFieldErrors() {
        return fieldErrors;
    }

    public Integer getRetryAfterSeconds() {
        return retryAfterSeconds;
    }

    public String getResourceId() {
        return resourceId;
    }

    public static ApiException unauthorized(String message) {
        return new ApiException(HttpStatus.UNAUTHORIZED, "AUTH_401_EXPIRED", message, null, null, null);
    }

    public static ApiException forbidden(String message) {
        return new ApiException(HttpStatus.FORBIDDEN, "AUTH_403_UNVERIFIED", message, null, null, null);
    }

    public static ApiException notFound(String message, String resourceId) {
        return new ApiException(HttpStatus.NOT_FOUND, "RESOURCE_404_NOT_FOUND", message, null, null, resourceId);
    }

    public static ApiException conflict(String message) {
        return new ApiException(HttpStatus.CONFLICT, "CONFLICT_409", message, null, null, null);
    }

    public static ApiException validation(String message, Map<String, String> fieldErrors) {
        return new ApiException(HttpStatus.UNPROCESSABLE_ENTITY, "VALIDATION_ERROR", message, fieldErrors, null, null);
    }

    public static ApiException rateLimited(String message, int retryAfterSeconds) {
        return new ApiException(
                HttpStatus.TOO_MANY_REQUESTS,
                "RATE_LIMIT_LOCKED",
                message,
                null,
                retryAfterSeconds,
                null);
    }
}
