package com.unibook.lab.repository;

import com.unibook.lab.entity.UserSession;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserSessionRepository extends JpaRepository<UserSession, UUID> {

    Optional<UserSession> findByRefreshTokenHash(String refreshTokenHash);

    Optional<UserSession> findByIdAndUserId(UUID id, UUID userId);

    List<UserSession> findAllByUserIdAndRevokedAtIsNullAndExpiresAtAfterOrderByLastActiveAtDesc(
            UUID userId,
            Instant now
    );

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update UserSession s set s.revokedAt = :revokedAt "
            + "where s.user.id = :userId and s.id <> :currentSessionId and s.revokedAt is null")
    int revokeOtherSessions(
            @Param("userId") UUID userId,
            @Param("currentSessionId") UUID currentSessionId,
            @Param("revokedAt") Instant revokedAt
    );
}
