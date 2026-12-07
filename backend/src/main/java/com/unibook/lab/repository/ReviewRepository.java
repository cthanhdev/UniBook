package com.unibook.lab.repository;

import com.unibook.lab.entity.Review;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ReviewRepository extends JpaRepository<Review, UUID> {

    List<Review> findAllByTargetUserIdOrderByCreatedAtDesc(UUID targetUserId);
}
