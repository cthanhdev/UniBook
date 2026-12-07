package com.unibook.lab.service;

import com.unibook.lab.dto.catalog.CampusDto;
import com.unibook.lab.dto.catalog.CourseOptionDto;
import com.unibook.lab.dto.catalog.UniversityDto;
import com.unibook.lab.dto.listing.CoursePriceGuideDto;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Course;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Provides university, campus, and course catalog reads for onboarding and discovery.
 */
@Service
@Transactional(readOnly = true)
public class CatalogService {

    private static final Pattern COURSE_CODE_PATTERN = Pattern.compile("^[A-Z0-9]{4,16}$");
    private static final int DEFAULT_MIN_PRICE_VND = 30000;
    private static final int DEFAULT_MAX_PRICE_VND = 70000;
    private static final int DEFAULT_SUGGESTED_PRICE_VND = 45000;

    private final UniversityRepository universityRepository;
    private final CampusRepository campusRepository;
    private final CourseRepository courseRepository;
    private final ListingRepository listingRepository;
    private final UserNextSemesterCourseRepository nextSemesterCourseRepository;

    public CatalogService(
            UniversityRepository universityRepository,
            CampusRepository campusRepository,
            CourseRepository courseRepository,
            ListingRepository listingRepository,
            UserNextSemesterCourseRepository nextSemesterCourseRepository
    ) {
        this.universityRepository = universityRepository;
        this.campusRepository = campusRepository;
        this.courseRepository = courseRepository;
        this.listingRepository = listingRepository;
        this.nextSemesterCourseRepository = nextSemesterCourseRepository;
    }

    public List<UniversityDto> getUniversities() {
        return universityRepository.findAllBySupportedTrueOrderByShortCodeAsc().stream()
                .map(u -> new UniversityDto(
                        u.getId(),
                        u.getName(),
                        u.getShortCode(),
                        u.getAllowedEmailDomain(),
                        u.isSupported()))
                .toList();
    }

    public List<CampusDto> getCampuses(String universityId) {
        List<Campus> campuses;
        if (universityId != null && !universityId.isBlank()) {
            if (!universityRepository.existsById(universityId)) {
                throw ApiException.notFound("Không tìm thấy trường đại học.", universityId);
            }
            campuses = campusRepository.findAllByUniversityIdOrderByIdAsc(universityId);
        } else {
            campuses = campusRepository.findAllByOrderByIdAsc();
        }

        List<CampusDto> result = new ArrayList<>();
        result.add(new CampusDto("all", "Tất cả cơ sở", "Toàn trường", false));
        for (Campus c : campuses) {
            result.add(new CampusDto(c.getId(), c.getShortLabel(), c.getFullName(), c.isNewLaunchEmpty()));
        }
        return result;
    }

    public List<CourseOptionDto> getCoursesByUniversity(String universityId) {
        if (!universityRepository.existsById(universityId)) {
            throw ApiException.notFound("Không tìm thấy trường đại học.", universityId);
        }
        Map<String, Integer> activeCounts = new HashMap<>();
        for (Object[] row : listingRepository.countVisibleByCourseCode(ListingStatus.ACTIVE)) {
            if (row[0] != null && row[1] instanceof Number count) {
                activeCounts.put(row[0].toString().toUpperCase(Locale.ROOT), count.intValue());
            }
        }
        return courseRepository.findAllByUniversityIdOrderByCodeAsc(universityId).stream()
                .map(c -> new CourseOptionDto(
                        c.getCode(),
                        c.getName(),
                        c.getCredits(),
                        c.getSemesterLabel(),
                        activeCounts.getOrDefault(c.getCode().toUpperCase(Locale.ROOT), 0)))
                .toList();
    }

    public CoursePriceGuideDto getCoursePriceGuide(String rawCourseCode) {
        String code = rawCourseCode == null ? "" : rawCourseCode.trim().toUpperCase(Locale.ROOT);
        if (!COURSE_CODE_PATTERN.matcher(code).matches()) {
            throw ApiException.validation(
                    "Mã môn học không hợp lệ.",
                    Map.of("courseCode", "Mã môn phải gồm 4-16 ký tự chữ hoặc số (VD: MT1005).")
            );
        }

        int demandCount = Math.max(1, nextSemesterCourseRepository.countByCourseCodeIgnoreCase(code));
        Course course = courseRepository.findById(code).orElse(null);
        if (course == null) {
            return new CoursePriceGuideDto(
                    code,
                    "Học phần " + code,
                    DEFAULT_MIN_PRICE_VND,
                    DEFAULT_MAX_PRICE_VND,
                    DEFAULT_SUGGESTED_PRICE_VND,
                    demandCount
            );
        }

        return new CoursePriceGuideDto(
                course.getCode(),
                course.getName(),
                course.getMinPriceVnd(),
                course.getMaxPriceVnd(),
                course.getSuggestedPriceVnd(),
                demandCount
        );
    }
}
