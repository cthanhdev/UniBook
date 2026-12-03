package com.unibook.lab.repository;

import com.unibook.lab.entity.Campus;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CampusRepository extends JpaRepository<Campus, String> {

    List<Campus> findAllByOrderByIdAsc();

    List<Campus> findAllByUniversityIdOrderByIdAsc(String universityId);
}
