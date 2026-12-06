package com.unibook.lab.repository;

import com.unibook.lab.entity.IdCardStatus;
import com.unibook.lab.entity.IdCardSubmission;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface IdCardSubmissionRepository extends JpaRepository<IdCardSubmission, UUID> {

    Optional<IdCardSubmission> findFirstByUserIdOrderBySubmittedAtDesc(UUID userId);

    Optional<IdCardSubmission> findByIdAndUserId(UUID id, UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from IdCardSubmission s where s.id = :id")
    Optional<IdCardSubmission> findByIdForUpdate(@Param("id") UUID id);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from IdCardSubmission s where s.id = :id and s.user.id = :userId")
    Optional<IdCardSubmission> findByIdAndUserIdForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);

    boolean existsByUserIdAndStatus(UUID userId, IdCardStatus status);

    boolean existsByObjectKey(String objectKey);

    @EntityGraph(attributePaths = {"university"})
    List<IdCardSubmission> findAllByStatusOrderBySubmittedAtAsc(IdCardStatus status);
}
