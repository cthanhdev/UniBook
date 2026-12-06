package com.unibook.lab.repository;

import com.unibook.lab.entity.OtpChallenge;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface OtpChallengeRepository extends JpaRepository<OtpChallenge, UUID> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from OtpChallenge o where o.id = :id")
    Optional<OtpChallenge> findByIdForUpdate(@Param("id") UUID id);

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseAndLockedUntilAfterOrderByCreatedAtDesc(
            String email,
            Instant now
    );

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseOrderByCreatedAtDesc(String email);

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseAndUsedAtIsNotNullOrderByUsedAtDesc(String email);

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseAndLockedUntilNotNullOrderByLockedUntilDesc(String email);

    @Query("select coalesce(sum(o.failedAttempts), 0) from OtpChallenge o "
            + "where lower(o.email) = lower(:email) and o.usedAt is null and o.createdAt >= :since")
    int sumUnusedFailedAttemptsSince(@Param("email") String email, @Param("since") Instant since);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update OtpChallenge o set o.invalidated = true "
            + "where lower(o.email) = lower(:email) and o.invalidated = false and o.usedAt is null")
    int invalidateActiveChallengesByEmail(@Param("email") String email);
}
