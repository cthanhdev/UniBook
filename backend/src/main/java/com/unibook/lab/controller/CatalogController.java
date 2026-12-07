package com.unibook.lab.controller;

import com.unibook.lab.dto.catalog.CampusDto;
import com.unibook.lab.dto.catalog.CourseOptionDto;
import com.unibook.lab.dto.catalog.UniversityDto;
import com.unibook.lab.dto.listing.CoursePriceGuideDto;
import com.unibook.lab.service.CatalogService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
@Tag(name = "Catalog", description = "Universities, campuses, and courses")
public class CatalogController {

    private final CatalogService catalogService;

    public CatalogController(CatalogService catalogService) {
        this.catalogService = catalogService;
    }

    @GetMapping("/universities")
    @Operation(summary = "Get supported universities (M-AUTH-01)")
    public List<UniversityDto> getUniversities() {
        return catalogService.getUniversities();
    }

    @GetMapping("/campuses")
    @Operation(summary = "Get campus handover zones (M-DISC-01)")
    public List<CampusDto> getCampuses(@RequestParam(required = false) String universityId) {
        return catalogService.getCampuses(universityId);
    }

    @GetMapping("/universities/{universityId}/courses")
    @Operation(summary = "Get suggested courses for a university (M-AUTH-08)")
    public List<CourseOptionDto> getCourses(@PathVariable String universityId) {
        return catalogService.getCoursesByUniversity(universityId);
    }

    @GetMapping("/courses/{courseCode}/price-guide")
    @Operation(summary = "Get suggested student price range & next-semester demand for a course (M-LIST-01)")
    public CoursePriceGuideDto getCoursePriceGuide(@PathVariable String courseCode) {
        return catalogService.getCoursePriceGuide(courseCode);
    }
}
