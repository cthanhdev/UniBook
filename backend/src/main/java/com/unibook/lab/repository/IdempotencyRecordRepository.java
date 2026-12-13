package com.unibook.lab.repository;

import com.unibook.lab.entity.IdempotencyRecord;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface IdempotencyRecordRepository extends JpaRepository<IdempotencyRecord, UUID> {

    Optional<IdempotencyRecord> findByScopeKeyAndEndpointAndIdempotencyKey(
            String scopeKey,
            String endpoint,
            String idempotencyKey
    );
}
