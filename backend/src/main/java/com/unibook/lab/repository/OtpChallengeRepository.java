package com.unibook.lab.repository;

import com.unibook.lab.entity.OtpChallenge;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface OtpChallengeRepository extends JpaRepository<OtpChallenge, UUID> {

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseAndLockedUntilAfterOrderByCreatedAtDesc(
            String email,
            Instant now
    );

    Optional<OtpChallenge> findFirstByEmailIgnoreCaseOrderByCreatedAtDesc(String email);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update OtpChallenge o set o.invalidated = true "
            + "where lower(o.email) = lower(:email) and o.invalidated = false and o.usedAt is null")
    int invalidateActiveChallengesByEmail(@Param("email") String email);
}
