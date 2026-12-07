package com.unibook.lab.repository;

import com.unibook.lab.entity.UserNextSemesterCourse;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserNextSemesterCourseRepository extends JpaRepository<UserNextSemesterCourse, Long> {

    List<UserNextSemesterCourse> findAllByUserIdOrderByIdAsc(UUID userId);

    boolean existsByUserIdAndCourseCode(UUID userId, String courseCode);

    void deleteByUserIdAndCourseCode(UUID userId, String courseCode);

    void deleteAllByUserId(UUID userId);

    int countByCourseCodeIgnoreCase(String courseCode);

    int countByCourseCodeIgnoreCaseAndUserIdNot(String courseCode, UUID userId);
}
