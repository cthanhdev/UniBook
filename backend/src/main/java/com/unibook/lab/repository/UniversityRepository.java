package com.unibook.lab.repository;

import com.unibook.lab.entity.University;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UniversityRepository extends JpaRepository<University, String> {

    List<University> findAllBySupportedTrueOrderByShortCodeAsc();
}
