package com.unibook.lab.repository;

import com.unibook.lab.entity.Course;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CourseRepository extends JpaRepository<Course, String> {

    List<Course> findAllByUniversityIdOrderByCodeAsc(String universityId);
}
