package com.unibook.lab.repository;

import com.unibook.lab.entity.IdCardStatus;
import com.unibook.lab.entity.IdCardSubmission;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface IdCardSubmissionRepository extends JpaRepository<IdCardSubmission, UUID> {

    Optional<IdCardSubmission> findFirstByUserIdOrderBySubmittedAtDesc(UUID userId);

    Optional<IdCardSubmission> findByIdAndUserId(UUID id, UUID userId);

    boolean existsByUserIdAndStatus(UUID userId, IdCardStatus status);

    List<IdCardSubmission> findAllByStatusOrderBySubmittedAtAsc(IdCardStatus status);
}
