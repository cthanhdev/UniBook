package com.unibook.lab.repository;

import com.unibook.lab.entity.User;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, UUID> {

    Optional<User> findByEmailIgnoreCase(String email);

    Optional<User> findByUniversityIdAndMssv(String universityId, String mssv);

    boolean existsByEmailIgnoreCase(String email);
}
