package com.unibook.lab.exception;

import jakarta.validation.ConstraintViolationException;
import java.util.LinkedHashMap;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.validation.FieldError;
import org.springframework.web.HttpMediaTypeNotSupportedException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.HandlerMethodValidationException;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

/**
 * Translates domain, validation, and unexpected exceptions into `ApiErrorResponse`.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<ApiErrorResponse> handleApiException(ApiException ex) {
        return ResponseEntity.status(ex.getStatus())
                .body(ApiErrorResponse.of(
                        ex.getCode(),
                        ex.getMessage(),
                        ex.getStatus().value(),
                        ex.getFieldErrors(),
                        ex.getRetryAfterSeconds(),
                        ex.getResourceId()));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiErrorResponse> handleValidation(MethodArgumentNotValidException ex) {
        Map<String, String> fieldErrors = new LinkedHashMap<>();
        for (FieldError err : ex.getBindingResult().getFieldErrors()) {
            fieldErrors.putIfAbsent(err.getField(), err.getDefaultMessage());
        }
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Thông tin nhập chưa hợp lệ. Vui lòng kiểm tra lại.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        fieldErrors,
                        null,
                        null));
    }

    @ExceptionHandler(ConstraintViolationException.class)
    public ResponseEntity<ApiErrorResponse> handleConstraintViolation(ConstraintViolationException ex) {
        Map<String, String> fieldErrors = new LinkedHashMap<>();
        ex.getConstraintViolations().forEach(v ->
                fieldErrors.putIfAbsent(v.getPropertyPath().toString(), v.getMessage()));
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Tham số truy vấn chưa hợp lệ.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        fieldErrors,
                        null,
                        null));
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiErrorResponse> handleMalformedBody(HttpMessageNotReadableException ex) {
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Định dạng JSON gửi lên không hợp lệ.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        null,
                        null,
                        null));
    }

    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<ApiErrorResponse> handleTypeMismatch(MethodArgumentTypeMismatchException ex) {
        String param = ex.getName() != null ? ex.getName() : "parameter";
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Tham số '" + param + "' không đúng định dạng.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        Map.of(param, "Giá trị tham số không đúng định dạng."),
                        null,
                        null));
    }

    @ExceptionHandler(MissingServletRequestParameterException.class)
    public ResponseEntity<ApiErrorResponse> handleMissingParam(MissingServletRequestParameterException ex) {
        String param = ex.getParameterName();
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Thiếu tham số bắt buộc '" + param + "'.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        Map.of(param, "Tham số này là bắt buộc."),
                        null,
                        null));
    }

    @ExceptionHandler(HandlerMethodValidationException.class)
    public ResponseEntity<ApiErrorResponse> handleMethodValidation(HandlerMethodValidationException ex) {
        Map<String, String> fieldErrors = new LinkedHashMap<>();
        ex.getParameterValidationResults().forEach(result -> {
            String param = result.getMethodParameter().getParameterName();
            String key = param != null ? param : "parameter";
            result.getResolvableErrors().forEach(err ->
                    fieldErrors.putIfAbsent(key, err.getDefaultMessage() != null ? err.getDefaultMessage() : "Giá trị không hợp lệ."));
        });
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                .body(ApiErrorResponse.of(
                        "VALIDATION_ERROR",
                        "Tham số yêu cầu chưa hợp lệ.",
                        HttpStatus.UNPROCESSABLE_ENTITY.value(),
                        fieldErrors.isEmpty() ? null : fieldErrors,
                        null,
                        null));
    }

    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<ApiErrorResponse> handleNoResourceFound(NoResourceFoundException ex) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(ApiErrorResponse.of(
                        "RESOURCE_404_NOT_FOUND",
                        "Không tìm thấy tài nguyên hoặc đường dẫn API.",
                        HttpStatus.NOT_FOUND.value(),
                        null,
                        null,
                        ex.getResourcePath()));
    }

    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ApiErrorResponse> handleMethodNotSupported(HttpRequestMethodNotSupportedException ex) {
        return ResponseEntity.status(HttpStatus.METHOD_NOT_ALLOWED)
                .body(ApiErrorResponse.of(
                        "METHOD_NOT_ALLOWED",
                        "Phương thức HTTP " + ex.getMethod() + " không được hỗ trợ cho đường dẫn này.",
                        HttpStatus.METHOD_NOT_ALLOWED.value(),
                        null,
                        null,
                        null));
    }

    @ExceptionHandler(HttpMediaTypeNotSupportedException.class)
    public ResponseEntity<ApiErrorResponse> handleMediaTypeNotSupported(HttpMediaTypeNotSupportedException ex) {
        return ResponseEntity.status(HttpStatus.UNSUPPORTED_MEDIA_TYPE)
                .body(ApiErrorResponse.of(
                        "UNSUPPORTED_MEDIA_TYPE",
                        "Định dạng Content-Type không được hỗ trợ.",
                        HttpStatus.UNSUPPORTED_MEDIA_TYPE.value(),
                        null,
                        null,
                        null));
    }

    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<ApiErrorResponse> handleDataIntegrityViolation(DataIntegrityViolationException ex) {
        log.warn("Data integrity violation mapped to 409 CONFLICT", ex);
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(ApiErrorResponse.of(
                        "CONFLICT_409",
                        "Dữ liệu bị trùng lặp hoặc xung đột ràng buộc. Vui lòng thử lại.",
                        HttpStatus.CONFLICT.value(),
                        null,
                        null,
                        null));
    }

    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ApiErrorResponse> handleAccessDenied(AccessDeniedException ex) {
        return ResponseEntity.status(HttpStatus.FORBIDDEN)
                .body(ApiErrorResponse.of(
                        "AUTH_403_UNVERIFIED",
                        "Bạn không có quyền thực hiện thao tác này.",
                        HttpStatus.FORBIDDEN.value(),
                        null,
                        null,
                        null));
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiErrorResponse> handleUnexpected(Exception ex) {
        log.error("Unhandled server exception", ex);
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(ApiErrorResponse.of(
                        "INTERNAL_ERROR",
                        "Hệ thống đang bận. Vui lòng thử lại sau.",
                        HttpStatus.INTERNAL_SERVER_ERROR.value(),
                        null,
                        null,
                        null));
    }
}
