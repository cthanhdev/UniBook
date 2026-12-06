package com.unibook.lab.repository;

import com.unibook.lab.entity.CourseAlert;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CourseAlertRepository extends JpaRepository<CourseAlert, Long> {

    boolean existsByUserIdAndCourseCode(UUID userId, String courseCode);

    void deleteByUserIdAndCourseCode(UUID userId, String courseCode);
}
