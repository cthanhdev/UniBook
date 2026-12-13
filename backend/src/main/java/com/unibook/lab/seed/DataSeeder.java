package com.unibook.lab.seed;

import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Course;
import com.unibook.lab.entity.Favorite;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingImage;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.Review;
import com.unibook.lab.entity.University;
import com.unibook.lab.entity.User;
import com.unibook.lab.entity.UserNextSemesterCourse;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.ReviewRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Seeds idempotent reference data and sample textbooks aligned with Flutter mock fixtures.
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
    private final ListingRepository listingRepository;
    private final ListingImageRepository listingImageRepository;
    private final FavoriteRepository favoriteRepository;
    private final ReviewRepository reviewRepository;

    public DataSeeder(
            UniversityRepository universityRepository,
            CampusRepository campusRepository,
            CourseRepository courseRepository,
            UserRepository userRepository,
            UserNextSemesterCourseRepository userNextSemesterCourseRepository,
            ListingRepository listingRepository,
            ListingImageRepository listingImageRepository,
            FavoriteRepository favoriteRepository,
            ReviewRepository reviewRepository
    ) {
        this.universityRepository = universityRepository;
        this.campusRepository = campusRepository;
        this.courseRepository = courseRepository;
        this.userRepository = userRepository;
        this.userNextSemesterCourseRepository = userNextSemesterCourseRepository;
        this.listingRepository = listingRepository;
        this.listingImageRepository = listingImageRepository;
        this.favoriteRepository = favoriteRepository;
        this.reviewRepository = reviewRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        University hcmut = seedUniversities();
        seedCampuses(hcmut);
        seedCourses(hcmut);
        seedUsersAndListings(hcmut);
    }

    private University seedUniversities() {
        List<University> universities = List.of(
                new University("hcmut", "ĐH Bách Khoa - ĐHQG TP.HCM", "HCMUT", "hcmut.edu.vn", true),
                new University("hcmus", "ĐH Khoa học Tự nhiên - ĐHQG TP.HCM", "HCMUS", "hcmus.edu.vn", true),
                new University("uit", "ĐH Công nghệ Thông tin - ĐHQG TP.HCM", "UIT", "uit.edu.vn", true),
                new University("hust", "ĐH Bách khoa Hà Nội", "HUST", "sis.hust.edu.vn", true)
        );
        int inserted = 0;
        for (University university : universities) {
            if (!universityRepository.existsById(university.getId())) {
                universityRepository.save(university);
                inserted++;
            }
        }
        if (inserted > 0) {
            log.info("Seeded {} universities", inserted);
        }
        return universityRepository.findById("hcmut").orElseThrow();
    }

    private void seedCampuses(University hcmut) {
        University hcmus = universityRepository.findById("hcmus").orElseThrow();
        University uit = universityRepository.findById("uit").orElseThrow();
        University hust = universityRepository.findById("hust").orElseThrow();
        List<Campus> campuses = List.of(
                new Campus("cs1", hcmut, "Cơ sở 1", "Cơ sở 1 — Lý Thường Kiệt", false),
                new Campus("cs2", hcmut, "Cơ sở 2", "Cơ sở 2 — Dĩ An", false),
                new Campus("new_campus", hcmut, "Cơ sở mới", "Cơ sở Mới (0 sách)", true),
                new Campus("hcmus_cs1", hcmus, "Cơ sở 1", "Cơ sở 1 — Nguyễn Văn Cừ", false),
                new Campus("hcmus_cs2", hcmus, "Cơ sở 2", "Cơ sở 2 — Linh Trung", false),
                new Campus("uit_cs1", uit, "Khu phố 6", "Khu phố 6 — Linh Trung, Thủ Đức", false),
                new Campus("hust_cs1", hust, "Giải Phóng", "Cơ sở Giải Phóng — Hai Bà Trưng", false)
        );
        int inserted = 0;
        for (Campus campus : campuses) {
            if (!campusRepository.existsById(campus.getId())) {
                campusRepository.save(campus);
                inserted++;
            }
        }
        if (inserted > 0) {
            log.info("Seeded {} campuses", inserted);
        }
    }

    private void seedCourses(University hcmut) {
        University hcmus = universityRepository.findById("hcmus").orElseThrow();
        University uit = universityRepository.findById("uit").orElseThrow();
        University hust = universityRepository.findById("hust").orElseThrow();
        List<Course> courses = List.of(
                new Course("CO2003", hcmut, "Cấu trúc dữ liệu & Giải thuật", 4, SEMESTER_2, 40000, 75000, 50000),
                new Course("MT2013", hcmut, "Xác suất & Thống kê", 3, SEMESTER_2, 30000, 60000, 42000),
                new Course("MT1005", hcmut, "Giải tích 2", 4, SEMESTER_2, 35000, 65000, 45000),
                new Course("CO2007", hcmut, "Kiến trúc Máy tính", 4, SEMESTER_2, 40000, 80000, 55000),
                new Course("MI1111", hcmut, "Xác suất Thống kê (Đại cương)", 3, SEMESTER_2, 30000, 55000, 40000),
                new Course("PH1003", hcmut, "Vật lý Đại cương 1", 4, SEMESTER_2, 30000, 60000, 42000),
                new Course("CO3005", hcmut, "Nguyên lý Ngôn ngữ Lập trình", 4, SEMESTER_2, 45000, 85000, 60000),
                new Course("CSC10001", hcmus, "Nhập môn Lập trình", 4, SEMESTER_2, 35000, 70000, 48000),
                new Course("CSC10004", hcmus, "Cấu trúc dữ liệu & Giải thuật", 4, SEMESTER_2, 40000, 75000, 52000),
                new Course("MTH00003", hcmus, "Vi tích phân 1B", 3, SEMESTER_2, 30000, 60000, 42000),
                new Course("IT001", uit, "Nhập môn Lập trình", 4, SEMESTER_2, 35000, 70000, 48000),
                new Course("IT003", uit, "Cấu trúc dữ liệu & Giải thuật", 4, SEMESTER_2, 40000, 75000, 52000),
                new Course("MA006", uit, "Giải tích", 4, SEMESTER_2, 32000, 62000, 45000),
                new Course("IT1110", hust, "Tin học đại cương", 4, SEMESTER_2, 35000, 68000, 46000),
                new Course("IT3011", hust, "Cấu trúc dữ liệu & Thuật toán", 4, SEMESTER_2, 40000, 78000, 54000),
                new Course("MI1114", hust, "Giải tích I", 4, SEMESTER_2, 32000, 62000, 44000)
        );
        int inserted = 0;
        for (Course course : courses) {
            if (!courseRepository.existsById(course.getCode())) {
                courseRepository.save(course);
                inserted++;
            }
        }
        if (inserted > 0) {
            log.info("Seeded {} courses", inserted);
        }
    }

    private void seedUsersAndListings(University hcmut) {
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();
        Campus cs2 = campusRepository.findById("cs2").orElseThrow();

        User minhAnh = seedUserIfMissing(
                hcmut, cs1, "minhanh@hcmut.edu.vn", "2210482", "Nguyễn Minh Anh", "K22", true, true, true, 4.9, 16, 18
        );
        User quocHuy = seedUserIfMissing(
                hcmut, cs1, "quochuy@hcmut.edu.vn", "2110889", "Trần Quốc Huy", "K21", true, true, true, 4.9, 18, 22
        );
        seedUserIfMissing(
                hcmut, cs2, "baongoc@hcmut.edu.vn", "2310114", "Lê Bảo Ngọc", "K23", false, true, false, 5.0, 0, 0
        );

        for (String courseCode : List.of("CO2003", "MT2013", "MT1005")) {
            if (!userNextSemesterCourseRepository.existsByUserIdAndCourseCode(minhAnh.getId(), courseCode)) {
                Course course = courseRepository.findById(courseCode).orElseThrow();
                userNextSemesterCourseRepository.save(new UserNextSemesterCourse(minhAnh, course));
            }
        }

        if (listingRepository.count() == 0) {
            seedListings(minhAnh, quocHuy, cs1, cs2);
            if (favoriteRepository.count() == 0) {
                seedFavorites(minhAnh);
            }
        }
        if (reviewRepository.count() == 0) {
            seedReviews(quocHuy, minhAnh);
        }
    }

    private void seedReviews(User quocHuy, User minhAnh) {
        Instant now = Instant.now();
        reviewRepository.saveAll(List.of(
                new Review(
                        quocHuy, "Nguyễn Minh Anh", "MA", "Đã xác minh SV • K22",
                        5.0, "CO2003", "Thư viện CS1", false, true,
                        "Sách bọc bìa cẩn thận, phần highlight cây AVL đúng trọng tâm thi giữa kỳ.",
                        now.minus(2, ChronoUnit.DAYS)
                ),
                new Review(
                        quocHuy, "Phạm Gia Bảo", "GB", "Đã xác minh SV • K22",
                        5.0, "CO3005", "Đổi sách • Sảnh A1", true, true,
                        "Đổi giáo trình 1-1 nhanh gọn, hẹn đúng giờ tại sảnh A1.",
                        now.minus(4, ChronoUnit.DAYS)
                ),
                new Review(
                        quocHuy, "Lê Hoàng Nam", "HN", "Đã xác minh SV • K23",
                        5.0, "CO2007", "Căng-tin H6", false, true,
                        "Sách gần như mới tinh, bạn bán còn gửi kèm slide ôn tập rất nhiệt tình.",
                        now.minus(7, ChronoUnit.DAYS)
                ),
                new Review(
                        quocHuy, "Võ Thảo Vy", "TV", "Đã xác minh SV • K21",
                        5.0, "MT2013", "Đổi sách • Thư viện CS1", true, false,
                        "Người mua rất lịch sự, kiểm sách nhanh và trao đổi rõ ràng.",
                        now.minus(10, ChronoUnit.DAYS)
                ),
                new Review(
                        quocHuy, "Đặng Khoa Nguyên", "KN", "Đã xác minh SV • K22",
                        4.0, "MI1111", "Thư viện Trung tâm ĐHQG", false, false,
                        "Nhận sách nhanh gọn, phản hồi chat khá nhanh.",
                        now.minus(14, ChronoUnit.DAYS)
                ),
                new Review(
                        minhAnh, "Trần Quốc Huy", "QH", "Đã xác minh SV • K21",
                        5.0, "MT2013", "Đổi sách • Thư viện CS1", true, true,
                        "Bộ đề thi kèm theo rất hữu ích, sách sạch sẽ như mô tả.",
                        now.minus(3, ChronoUnit.DAYS)
                ),
                new Review(
                        minhAnh, "Huỳnh Tấn Phát", "TP", "Đã xác minh SV • K23",
                        5.0, "PH1003", "Sảnh A1", false, true,
                        "Sách mới 95%, tặng thêm 5 đề thi giữa kỳ có đáp án chi tiết.",
                        now.minus(6, ChronoUnit.DAYS)
                ),
                new Review(
                        minhAnh, "Bùi Ngọc Hân", "NH", "Đã xác minh SV • K22",
                        4.0, "CO2003", "Căng-tin H6", false, false,
                        "Bạn đến đúng giờ hẹn, trao đổi vui vẻ.",
                        now.minus(9, ChronoUnit.DAYS)
                )
        ));
        log.info("Seeded 8 sample reviews for quochuy and minhanh");
    }

    private void seedFavorites(User minhAnh) {
        List<Listing> allListings = listingRepository.findAll();
        int seeded = 0;
        for (Listing listing : allListings) {
            boolean isCo2003Main = listing.getStatus() == ListingStatus.ACTIVE
                    && "CO2003".equals(listing.getCourseCode())
                    && !"minhanh@hcmut.edu.vn".equals(listing.getSeller().getEmail());
            boolean isCo2007 = listing.getStatus() == ListingStatus.ACTIVE
                    && "CO2007".equals(listing.getCourseCode());
            if ((isCo2003Main || isCo2007)
                    && !favoriteRepository.existsByUserIdAndListingId(minhAnh.getId(), listing.getId())) {
                favoriteRepository.save(new Favorite(minhAnh, listing));
                seeded++;
            }
        }
        if (seeded > 0) {
            log.info("Seeded {} sample favorites for {}", seeded, minhAnh.getEmail());
        }
    }

    private void seedListings(User minhAnh, User quocHuy, Campus cs1, Campus cs2) {
        String spotsCs1 = "[\"Thư viện CS1 (B1)\",\"Sảnh A1\",\"COD đồng kiểm KTX\"]";
        String spotsCs2 = "[\"Căng-tin H6 (CS2)\",\"Thư viện Trung tâm ĐHQG\",\"COD đồng kiểm\"]";

        Listing co2003Main = saveListing(
                quocHuy, cs1, "CO2003",
                "Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG",
                "Data Structures & Algo", "NXB ĐHQG 2023", "CSE • ĐHQG", "blue",
                ListingMode.SELL, 45000, 110000, null, 0, 92,
                "Bìa cứng ép plastic, gáy dán keo chắc chắn, highlight sạch ở Chương 2 và Chương 4.",
                "Highlight 14 tr", "[\"Tr. 45–60: Highlight thuật toán\",\"Tr. 112–118: Cây AVL\"]",
                "Tặng đề cương", spotsCs1, ListingStatus.ACTIVE
        );
        saveCo2003Highlights(co2003Main);

        Listing mt2013 = saveListing(
                minhAnh, cs1, "MT2013",
                "Giáo trình Xác suất Thống kê (Kèm bộ đề thi)",
                "Xác suất Thống kê", "Khoa Khoa Học Ứng Dụng", "KHUD", "mint",
                ListingMode.SWAP, 0, 75000, "CO2003 - Cấu trúc dữ liệu", 0, 88,
                "Sách giữ kỹ, chỉ ghi chú nhẹ bằng bút chì ở phần phân phối chuẩn.",
                "Ít đánh dấu", "[\"Tr. 32–40: Bảng phân phối chuẩn\"]",
                "Tặng bộ đề", spotsCs1, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(mt2013, "Giáo trình Xác suất & Thống kê", "Chương 3 • Trang 32–40");

        Listing co2007 = saveListing(
                quocHuy, cs2, "CO2007",
                "Kiến trúc Máy tính (Kèm slide ôn thi)",
                "Computer Architecture", "Khoa KH&KT Máy Tính", "CSE", "neutral",
                ListingMode.SELL, 50000, 95000, null, 0, 90,
                "Sách in rõ, hầu như chưa viết ghi chú lên trang bài tập.",
                "Chưa viết", "[\"Sạch đẹp như mới\"]",
                null, spotsCs2, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(co2007, "Pipeline & Bộ nhớ Cache", "Chương 4 • Trang 80–92");

        Listing mt1005 = saveListing(
                minhAnh, cs1, "MT1005",
                "Giải tích 2 Bài Tập & Lời giải chi tiết",
                "Giải tích 2", "Bộ môn Toán Ứng Dụng", "BMTU", "sand",
                ListingMode.SELL, 35000, 70000, null, 0, 86,
                "Sờn nhẹ góc bìa, bên trong sạch sẽ, đánh dấu công thức tích phân bội.",
                "Ít đánh dấu", "[\"Tr. 20–28: Tích phân bội\"]",
                "Tặng công thức", spotsCs1, ListingStatus.ACTIVE
        );
        mt1005.setHasActiveDeal(true);
        listingRepository.save(mt1005);
        saveDefaultHighlights(mt1005, "Tích phân bội & Giải tích vector", "Chương 2 • Trang 20–28");

        Listing mi1111 = saveListing(
                quocHuy, cs2, "MI1111",
                "Bài tập Xác suất Thống kê (Bản in đẹp)",
                "Xác suất ĐC", "Khoa Toán Tin", "TT", "peach",
                ListingMode.FREEBIE, 0, 50000, null, 0, 82,
                "Tặng 0đ cho sinh viên khóa dưới cần ôn thi gấp.",
                "Chưa viết", "[\"Tặng miễn phí tại CS2\"]",
                "Tặng 0đ sinh viên", spotsCs2, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(mi1111, "Biến ngẫu nhiên & Kỳ vọng", "Chương 1 • Trang 10–18");

        Listing ph1003 = saveListing(
                minhAnh, cs1, "PH1003",
                "Vật lý Đại cương 1 & Tập đề thi giữa kỳ",
                "Vật lý ĐC 1", "Bộ môn Vật Lý Kỹ Thuật", "VLKT", "blue",
                ListingMode.SELL, 30000, 65000, null, 0, 95,
                "Mới 95%, trang trắng sạch, tặng kèm 5 đề thi có đáp án.",
                "Chưa viết", "[\"Sạch hoàn toàn\"]",
                "Tặng 5 đề thi", spotsCs1, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(ph1003, "Động lực học chất điểm & Vật rắn", "Chương 2 • Trang 15–30");

        Listing co2003Alt = saveListing(
                minhAnh, cs2, "CO2003",
                "Cấu trúc dữ liệu & Giải thuật (Bản bài tập thực hành)",
                "CTDL Thực hành", "NXB ĐHQG 2024", "CSE", "mint",
                ListingMode.SELL, 55000, 115000, null, 0, 94,
                "Mới 94%, ít đánh dấu, phù hợp sinh viên học CS2 Dĩ An.",
                "Ít đánh dấu", "[\"Tr. 70–75: Cây cân bằng\"]",
                "Tặng slide code C++", spotsCs2, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(co2003Alt, "Cây tìm kiếm nhị phân & Bảng băm", "Chương 3 • Trang 70–75");

        Listing co3005 = saveListing(
                quocHuy, cs1, "CO3005",
                "Nguyên lý Ngôn ngữ Lập trình (Bản dịch chuẩn)",
                "PPL", "Khoa KH&KT Máy Tính", "CSE", "sand",
                ListingMode.SWAP, 0, 90000, "CO2007 - Kiến trúc Máy tính", 10000, 89,
                "Nhận đổi lấy Kiến trúc Máy tính hoặc bán bù chênh lệch nhẹ.",
                "Ít đánh dấu", "[\"Tr. 50–62: Lambda Calculus\"]",
                null, spotsCs1, ListingStatus.ACTIVE
        );
        saveDefaultHighlights(co3005, "Cú pháp & Ngữ nghĩa học hình thức", "Chương 3 • Trang 50–62");

        Listing soldSample = saveListing(
                quocHuy, cs1, "CO2003",
                "Giáo trình Cấu trúc dữ liệu (Bản in lần 1 — Đã bán)",
                "CTDL Bản 1", "NXB ĐHQG 2022", "CSE", "neutral",
                ListingMode.SELL, 40000, 100000, null, 0, 85,
                "Cuốn đã giao dịch hoàn tất để minh họa trạng thái SOLD.",
                "Ít đánh dấu", "[\"Tr. 30–38: Danh sách liên kết\"]",
                null, spotsCs1, ListingStatus.SOLD
        );
        saveDefaultHighlights(soldSample, "Danh sách liên kết & Ngăn xếp", "Chương 1 • Trang 30–38");

        log.info("Seeded 9 sample listings with highlight pages");
    }

    private Listing saveListing(
            User seller,
            Campus campus,
            String courseCode,
            String title,
            String coverShortTitle,
            String coverSubtitle,
            String publisherTag,
            String paletteName,
            ListingMode mode,
            int priceVnd,
            Integer originalPriceVnd,
            String swapTargetCourse,
            int swapDeltaVnd,
            int conditionPercent,
            String conditionDescription,
            String highlightLabel,
            String highlightTagsJson,
            String freebieDescription,
            String handoffSpotsJson,
            ListingStatus status
    ) {
        return listingRepository.save(new Listing(
                seller, campus, courseCode, title, coverShortTitle, coverSubtitle, publisherTag, paletteName,
                mode, priceVnd, originalPriceVnd, swapTargetCourse, swapDeltaVnd, conditionPercent,
                conditionDescription, highlightLabel, highlightTagsJson, freebieDescription, handoffSpotsJson, status
        ));
    }

    private void saveCo2003Highlights(Listing listing) {
        listingImageRepository.saveAll(List.of(
                new ListingImage(
                        listing, null, null, true, 0,
                        "Tr. Bìa", "Trang bìa & Tổng quan", "Bìa bọc plastic nguyên vẹn",
                        "GIÁO TRÌNH CẤU TRÚC DỮ LIỆU & GIẢI THUẬT",
                        "Bìa cứng ép plastic, gáy dán keo chắc chắn, không ẩm mốc hay bong trang.",
                        "Tình trạng thực tế: Mới 92% • Đã kiểm tra gáy",
                        "NXB ĐHQG TP.HCM • Tái bản 2023",
                        "(Giá bìa gốc 110.000đ)",
                        "\"Giữ sách rất kỹ, tặng kèm tập đề cương tóm tắt công thức.\"",
                        "Ảnh chụp bìa thật bằng camera, không chỉnh màu vượt thực tế."
                ),
                new ListingImage(
                        listing, null, null, false, 1,
                        "Tr. 48", "Chương 2 • Trang 45–60", "Tr. 45–60: Highlight thuật toán",
                        "2.3. Thuật toán QuickSort (Phân hoạch)",
                        "Ý tưởng: Chọn phần tử chốt (pivot) p, phân hoạch mảng A thành 2 đoạn.",
                        "Độ phức tạp trung bình O(n log n)",
                        "Trường hợp xấu nhất O(n^2)",
                        "(Hay ra câu 2 đề Giữa kỳ)",
                        "\"Nhớ kỹ bước chọn chốt Median-of-three!\"",
                        "Mực bút dạ màu đào nhạt, không lem sang mặt sau."
                ),
                new ListingImage(
                        listing, null, null, false, 2,
                        "Tr. 112", "Chương 4 • Trang 112–118", "Tr. 112–118: Ghi chú cây nhị phân",
                        "4.2. Cân bằng cây AVL (Xoay đơn & Xoay kép)",
                        "Khi |hL - hR| > 1, thực hiện xoay đơn hoặc xoay kép để giữ cân bằng.",
                        "Left-Left -> Xoay phải; Left-Right -> Xoay trái rồi xoay phải",
                        "Chiều cao cây AVL: O(log n)",
                        "(Áp dụng tìm kiếm nhanh)",
                        "\"Vẽ trục chữ V ngược cho trường hợp Left-Right.\"",
                        "Ghi chú bút mực mảnh sạch rõ nét ở lề trang."
                ),
                new ListingImage(
                        listing, null, null, false, 3,
                        "Tr. 148", "Chương 5 • Trang 148", "Tr. 148: Tóm tắt O(n)",
                        "5.4. Bảng băm & So sánh độ phức tạp",
                        "Tổng hợp bảng độ phức tạp tìm kiếm, chèn, xóa của 6 cấu trúc dữ liệu.",
                        "Hash Table trung bình: O(1) tra cứu",
                        "Bảng tổng hợp 6 cấu trúc dữ liệu trọng tâm",
                        "(Tiện ôn trước giờ thi 15 phút)",
                        "\"Đã đánh dấu sẵn các câu trắc nghiệm hay gài bẫy.\"",
                        "Chỉ highlight nhẹ 3 dòng tóm tắt, trang bài tập sạch."
                )
        ));
    }

    private void saveDefaultHighlights(Listing listing, String sectionTitle, String chapterLabel) {
        listingImageRepository.saveAll(List.of(
                new ListingImage(
                        listing, null, null, true, 0,
                        "Tr. Bìa", "Trang bìa", "Bìa thật giữ gìn kỹ",
                        listing.getTitle(),
                        listing.getConditionDescription(),
                        "Độ mới " + listing.getConditionPercent() + "% • " + listing.getHighlightLabel(),
                        listing.getCoverSubtitle(),
                        "(Ảnh chụp thực tế tại campus)",
                        "\"Kiểm tra gáy và trang sạch trước khi giao nhận.\"",
                        "Ảnh bìa rõ nét dưới ánh sáng tự nhiên."
                ),
                new ListingImage(
                        listing, null, null, false, 1,
                        "Tr. 36", chapterLabel, chapterLabel,
                        sectionTitle,
                        "Trang nội dung trọng tâm phục vụ ôn tập giữa kỳ và cuối kỳ.",
                        "Highlight nhẹ các định nghĩa chính",
                        "Công thức cốt lõi chương học",
                        "(Phù hợp môn " + listing.getCourseCode() + ")",
                        "\"Ghi chú ngắn gọn dễ theo dõi.\"",
                        "Chữ in sắc nét, không rách hay quăn góc."
                )
        ));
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
            boolean notificationPermissionGranted,
            double ratingAvg,
            int reviewCount,
            int completedDealsCount
    ) {
        return userRepository.findByEmailIgnoreCase(email)
                .orElseGet(() -> {
                    User user = new User(university, campus, email, mssv, fullName, cohort, verified);
                    user.setHasCompletedOnboarding(hasCompletedOnboarding);
                    user.setNotificationPermissionGranted(notificationPermissionGranted);
                    user.setRatingAvg(ratingAvg);
                    user.setReviewCount(reviewCount);
                    user.setCompletedDealsCount(completedDealsCount);
                    User saved = userRepository.save(user);
                    log.info("Seeded sample student {}", email);
                    return saved;
                });
    }
}
