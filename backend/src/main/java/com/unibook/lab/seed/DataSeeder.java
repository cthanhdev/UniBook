package com.unibook.lab.seed;

import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Course;
import com.unibook.lab.entity.University;
import com.unibook.lab.entity.User;
import com.unibook.lab.entity.UserNextSemesterCourse;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Seeds idempotent reference data aligned with Flutter mock fixtures.
 */
@Component
public class DataSeeder implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(DataSeeder.class);
    private static final String SEMESTER_2 = "Kỳ 2 (2026–2027)";

    private final UniversityRepository universityRepository;
    private final CampusRepository campusRepository;
    private final CourseRepository courseRepository;
    private final UserRepository userRepository;
    private final UserNextSemesterCourseRepository userNextSemesterCourseRepository;

    public DataSeeder(
            UniversityRepository universityRepository,
            CampusRepository campusRepository,
            CourseRepository courseRepository,
            UserRepository userRepository,
            UserNextSemesterCourseRepository userNextSemesterCourseRepository
    ) {
        this.universityRepository = universityRepository;
        this.campusRepository = campusRepository;
        this.courseRepository = courseRepository;
        this.userRepository = userRepository;
        this.userNextSemesterCourseRepository = userNextSemesterCourseRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        University hcmut = seedUniversities();
        seedCampuses(hcmut);
        seedCourses(hcmut);
        seedUsers(hcmut);
    }

    private University seedUniversities() {
        if (universityRepository.count() == 0) {
            universityRepository.saveAll(List.of(
                    new University("hcmut", "ĐH Bách Khoa - ĐHQG TP.HCM", "HCMUT", "hcmut.edu.vn", true),
                    new University("hcmus", "ĐH Khoa học Tự nhiên - ĐHQG TP.HCM", "HCMUS", "hcmus.edu.vn", true),
                    new University("uit", "ĐH Công nghệ Thông tin - ĐHQG TP.HCM", "UIT", "uit.edu.vn", true),
                    new University("hust", "ĐH Bách khoa Hà Nội", "HUST", "sis.hust.edu.vn", true)));
            log.info("Seeded 4 universities");
        }
        return universityRepository.findById("hcmut").orElseThrow();
    }

    private void seedCampuses(University hcmut) {
        if (campusRepository.count() == 0) {
            campusRepository.saveAll(List.of(
                    new Campus("cs1", hcmut, "Cơ sở 1", "Cơ sở 1 — Lý Thường Kiệt", false),
                    new Campus("cs2", hcmut, "Cơ sở 2", "Cơ sở 2 — Dĩ An", false),
                    new Campus("new_campus", hcmut, "Cơ sở mới", "Cơ sở Mới (0 sách)", true)));
            log.info("Seeded 3 campuses");
        }
    }

    private void seedCourses(University hcmut) {
        if (courseRepository.count() == 0) {
            courseRepository.saveAll(List.of(
                    new Course("CO2003", hcmut, "Cấu trúc dữ liệu & Giải thuật", 4, SEMESTER_2, 40000, 75000, 50000),
                    new Course("MT2013", hcmut, "Xác suất & Thống kê", 3, SEMESTER_2, 30000, 60000, 42000),
                    new Course("MT1005", hcmut, "Giải tích 2", 4, SEMESTER_2, 35000, 65000, 45000),
                    new Course("CO2007", hcmut, "Kiến trúc Máy tính", 4, SEMESTER_2, 40000, 80000, 55000),
                    new Course("MI1111", hcmut, "Xác suất Thống kê (Đại cương)", 3, SEMESTER_2, 30000, 55000, 40000),
                    new Course("PH1003", hcmut, "Vật lý Đại cương 1", 4, SEMESTER_2, 30000, 60000, 42000),
                    new Course("CO3005", hcmut, "Nguyên lý Ngôn ngữ Lập trình", 4, SEMESTER_2, 45000, 85000, 60000)));
            log.info("Seeded 7 courses");
        }
    }

    private void seedUsers(University hcmut) {
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();
        Campus cs2 = campusRepository.findById("cs2").orElseThrow();

        User minhAnh = seedUserIfMissing(
                hcmut,
                cs1,
                "minhanh@hcmut.edu.vn",
                "2210482",
                "Nguyễn Minh Anh",
                "K22",
                true,
                true,
                true
        );

        seedUserIfMissing(
                hcmut,
                cs1,
                "quochuy@hcmut.edu.vn",
                "2110889",
                "Trần Quốc Huy",
                "K21",
                true,
                true,
                true
        );

        seedUserIfMissing(
                hcmut,
                cs2,
                "baongoc@hcmut.edu.vn",
                "2310114",
                "Lê Bảo Ngọc",
                "K23",
                false,
                true,
                false
        );

        for (String courseCode : List.of("CO2003", "MT2013", "MT1005")) {
            if (!userNextSemesterCourseRepository.existsByUserIdAndCourseCode(minhAnh.getId(), courseCode)) {
                Course course = courseRepository.findById(courseCode).orElseThrow();
                userNextSemesterCourseRepository.save(new UserNextSemesterCourse(minhAnh, course));
            }
        }
    }

    private User seedUserIfMissing(
            University university,
            Campus campus,
            String email,
            String mssv,
            String fullName,
            String cohort,
            boolean verified,
            boolean hasCompletedOnboarding,
            boolean notificationPermissionGranted
    ) {
        return userRepository.findByEmailIgnoreCase(email)
                .orElseGet(() -> {
                    User user = new User(university, campus, email, mssv, fullName, cohort, verified);
                    user.setHasCompletedOnboarding(hasCompletedOnboarding);
                    user.setNotificationPermissionGranted(notificationPermissionGranted);
                    User saved = userRepository.save(user);
                    log.info("Seeded sample student {}", email);
                    return saved;
                });
    }
}
