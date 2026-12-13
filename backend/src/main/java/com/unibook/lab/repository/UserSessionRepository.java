package com.unibook.lab.repository;

import com.unibook.lab.entity.UserSession;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserSessionRepository extends JpaRepository<UserSession, UUID> {

    Optional<UserSession> findByRefreshTokenHash(String refreshTokenHash);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from UserSession s join fetch s.user where s.refreshTokenHash = :hash")
    Optional<UserSession> findByRefreshTokenHashForUpdate(@Param("hash") String hash);

    boolean existsByIdAndUserIdAndRevokedAtIsNullAndExpiresAtAfter(UUID id, UUID userId, Instant now);

    @Query("select u.verified from UserSession s join s.user u "
            + "where s.id = :id and u.id = :userId and s.revokedAt is null and s.expiresAt > :now")
    Optional<Boolean> findVerifiedFlagIfActiveSession(
            @Param("id") UUID id,
            @Param("userId") UUID userId,
            @Param("now") Instant now
    );

    Optional<UserSession> findByIdAndUserId(UUID id, UUID userId);

    List<UserSession> findAllByUserIdAndRevokedAtIsNullAndExpiresAtAfterOrderByLastActiveAtDesc(
            UUID userId,
            Instant now
    );

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update UserSession s set s.revokedAt = :revokedAt "
            + "where s.user.id = :userId and s.id <> :currentSessionId "
            + "and s.revokedAt is null and s.expiresAt > :revokedAt")
    int revokeOtherSessions(
            @Param("userId") UUID userId,
            @Param("currentSessionId") UUID currentSessionId,
            @Param("revokedAt") Instant revokedAt
    );
}
