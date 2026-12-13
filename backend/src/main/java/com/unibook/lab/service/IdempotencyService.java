package com.unibook.lab.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.IdempotencyRecord;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.IdempotencyRecordRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import java.util.function.Supplier;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Enforces `Idempotency-Key` deduplication for critical write endpoints (`POST /listings`, `POST /verification/id-card`).
 */
@Service
public class IdempotencyService {

    private static final Duration KEY_TTL = Duration.ofHours(24);
    private static final int MAX_KEY_LENGTH = 128;

    private final IdempotencyRecordRepository repository;
    private final ObjectMapper objectMapper;

    public IdempotencyService(IdempotencyRecordRepository repository, ObjectMapper objectMapper) {
        this.repository = repository;
        this.objectMapper = objectMapper;
    }

    @Transactional(noRollbackFor = ApiException.class)
    public <T> T execute(
            String scopeKey,
            String endpoint,
            String rawIdempotencyKey,
            Object requestPayload,
            Class<T> responseType,
            Supplier<T> action
    ) {
        if (rawIdempotencyKey == null || rawIdempotencyKey.isBlank()) {
            return action.get();
        }
        String key = rawIdempotencyKey.trim();
        if (key.length() > MAX_KEY_LENGTH) {
            key = key.substring(0, MAX_KEY_LENGTH);
        }

        String requestHash = hashPayload(requestPayload);
        Instant now = Instant.now();

        IdempotencyRecord existing = repository
                .findByScopeKeyAndEndpointAndIdempotencyKey(scopeKey, endpoint, key)
                .orElse(null);
        if (existing != null) {
            if (existing.getExpiresAt().isAfter(now)) {
                if (!existing.getRequestHash().equals(requestHash)) {
                    throw ApiException.conflict("Idempotency-Key đã được sử dụng cho một nội dung yêu cầu khác.");
                }
                try {
                    return objectMapper.readValue(existing.getResponseJson(), responseType);
                } catch (JsonProcessingException ex) {
                    throw new IllegalStateException("Failed to deserialize cached idempotency response", ex);
                }
            }
            repository.delete(existing);
            repository.flush();
        }

        T result = action.get();
        try {
            String responseJson = objectMapper.writeValueAsString(result);
            repository.save(new IdempotencyRecord(
                    scopeKey,
                    endpoint,
                    key,
                    requestHash,
                    responseJson,
                    now.plus(KEY_TTL)
            ));
        } catch (JsonProcessingException ex) {
            throw new IllegalStateException("Failed to serialize idempotency response", ex);
        }
        return result;
    }

    private String hashPayload(Object requestPayload) {
        try {
            String json = objectMapper.writeValueAsString(requestPayload);
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(json.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (JsonProcessingException | NoSuchAlgorithmException ex) {
            throw new IllegalStateException("Failed to hash idempotency payload", ex);
        }
    }
}
