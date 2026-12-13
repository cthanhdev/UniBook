package com.unibook.lab.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.dto.auth.AuthTokenResponseDto;
import com.unibook.lab.dto.verification.CancelIdCardResponseDto;
import com.unibook.lab.dto.verification.CapabilitiesDto;
import com.unibook.lab.dto.verification.DevIdCardDecisionDto;
import com.unibook.lab.dto.verification.DevPendingIdCardDto;
import com.unibook.lab.dto.verification.IdCardSubmissionDto;
import com.unibook.lab.dto.verification.IdCardSubmitRequestDto;
import com.unibook.lab.dto.verification.IdCardSubmitResponseDto;
import com.unibook.lab.dto.verification.NextSemesterSettingsDto;
import com.unibook.lab.dto.verification.PresignRequestDto;
import com.unibook.lab.dto.verification.PresignResponseDto;
import com.unibook.lab.entity.Course;
import com.unibook.lab.entity.IdCardStatus;
import com.unibook.lab.entity.IdCardSubmission;
import com.unibook.lab.entity.University;
import com.unibook.lab.entity.User;
import com.unibook.lab.entity.UserNextSemesterCourse;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.IdCardSubmissionRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.security.AuthenticatedUser;
import java.time.Duration;
import java.time.Instant;
import java.time.YearMonth;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Handles backup Student ID Card uploads via MinIO private presigned URLs,
 * 403 capability gates, next-semester course selection, and LAB dev review decisions.
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class VerificationService {

    private static final int PRESIGN_EXPIRY_SECONDS = 300;
    private static final Pattern MSSV_PATTERN = Pattern.compile("^[A-Za-z0-9]{5,32}$");
    private static final Pattern COURSE_CODE_PATTERN = Pattern.compile("^[A-Z0-9]{4,16}$");
    private static final Pattern ID_CARD_OBJECT_KEY_PATTERN =
            Pattern.compile("^id-cards/\\d{4}-\\d{2}/[A-Za-z0-9_-]+\\.(webp|jpg|png)$");
    private static final Map<String, String> ALLOWED_IMAGE_TYPES = Map.of(
            "image/webp", "webp",
            "image/jpeg", "jpg",
            "image/png", "png"
    );
    private static final List<String> DEFAULT_REJECTION_TIPS = List.of(
            "Tránh đèn flash chiếu thẳng vào thẻ",
            "Chụp đủ 4 góc mặt trước trên nền phẳng",
            "Đảm bảo rõ MSSV và tên trường"
    );

    private final IdCardSubmissionRepository submissionRepository;
    private final UniversityRepository universityRepository;
    private final UserRepository userRepository;
    private final CourseRepository courseRepository;
    private final UserNextSemesterCourseRepository nextCourseRepository;
    private final MinioStorageService minioStorageService;
    private final AuthService authService;
    private final ObjectMapper objectMapper;

    public VerificationService(
            IdCardSubmissionRepository submissionRepository,
            UniversityRepository universityRepository,
            UserRepository userRepository,
            CourseRepository courseRepository,
            UserNextSemesterCourseRepository nextCourseRepository,
            MinioStorageService minioStorageService,
            AuthService authService,
            ObjectMapper objectMapper
    ) {
        this.submissionRepository = submissionRepository;
        this.universityRepository = universityRepository;
        this.userRepository = userRepository;
        this.courseRepository = courseRepository;
        this.nextCourseRepository = nextCourseRepository;
        this.minioStorageService = minioStorageService;
        this.authService = authService;
        this.objectMapper = objectMapper;
    }

    public PresignResponseDto createIdCardPresign(PresignRequestDto request) {
        String contentType = request.contentType().trim().toLowerCase(Locale.ROOT);
        String ext = ALLOWED_IMAGE_TYPES.get(contentType);
        if (ext == null) {
            throw ApiException.validation(
                    "Định dạng ảnh thẻ sinh viên không được hỗ trợ.",
                    Map.of("contentType", "Chỉ hỗ trợ ảnh WebP, JPEG hoặc PNG.")
            );
        }

        YearMonth ym = YearMonth.now(ZoneOffset.UTC);
        String objectKey = String.format("id-cards/%04d-%02d/%s.%s", ym.getYear(), ym.getMonthValue(), UUID.randomUUID(), ext);
        String uploadUrl = minioStorageService.presignPut(
                minioStorageService.getPrivateBucket(),
                objectKey,
                PRESIGN_EXPIRY_SECONDS
        );
        return new PresignResponseDto(objectKey, uploadUrl, PRESIGN_EXPIRY_SECONDS);
    }

    public IdCardSubmitResponseDto submitIdCard(AuthenticatedUser principal, IdCardSubmitRequestDto request) {
        String universityId = request.universityId().trim();
        String fullName = request.fullName().trim();
        String mssv = request.mssv().trim();
        String objectKey = request.maskedCardObjectKey().trim();

        Map<String, String> fieldErrors = new LinkedHashMap<>();
        University university = universityRepository.findById(universityId).orElse(null);
        if (university == null) {
            fieldErrors.put("universityId", "Trường đại học không hợp lệ.");
        } else if (!university.isSupported()) {
            fieldErrors.put("universityId", "Trường đại học hiện chưa được hỗ trợ.");
        }
        if (fullName.length() < 2) {
            fieldErrors.put("fullName", "Vui lòng nhập đầy đủ họ và tên in trên thẻ sinh viên.");
        }
        if (!MSSV_PATTERN.matcher(mssv).matches()) {
            fieldErrors.put("mssv", "MSSV cần ít nhất 5 ký tự chữ hoặc số hợp lệ.");
        }
        if (objectKey.isEmpty()) {
            fieldErrors.put("maskedCardObjectKey", "Thiếu đường dẫn ảnh thẻ đã tải lên.");
        } else if (!ID_CARD_OBJECT_KEY_PATTERN.matcher(objectKey).matches()) {
            fieldErrors.put("maskedCardObjectKey", "Đường dẫn ảnh thẻ không đúng định dạng quy định.");
        }
        if (!fieldErrors.isEmpty()) {
            throw ApiException.validation("Thông tin nộp thẻ sinh viên chưa hợp lệ.", fieldErrors);
        }

        if (submissionRepository.existsByObjectKey(objectKey)) {
            throw ApiException.conflict("Đường dẫn ảnh thẻ đã được sử dụng cho hồ sơ khác.");
        }

        User user;
        AuthTokenResponseDto issuedTokens = null;
        if (principal != null) {
            user = userRepository.findById(principal.userId())
                    .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không hợp lệ."));
            if (submissionRepository.existsByUserIdAndStatus(user.getId(), IdCardStatus.PENDING_24H)) {
                throw ApiException.conflict("Bạn đang có hồ sơ thẻ sinh viên chờ duyệt. Vui lòng hủy hồ sơ cũ trước khi gửi lại.");
            }
        } else {
            user = createUnverifiedUserForIdCard(university, mssv, fullName);
            issuedTokens = authService.createSessionForUser(user, request.deviceName());
        }

        Instant now = Instant.now();
        boolean masked = request.autoMaskApplied() == null || request.autoMaskApplied();
        IdCardSubmission submission = new IdCardSubmission(
                user,
                university,
                fullName,
                mssv,
                objectKey,
                masked,
                IdCardStatus.PENDING_24H,
                now,
                now.plus(Duration.ofHours(24))
        );
        submission = submissionRepository.save(submission);

        return new IdCardSubmitResponseDto(
                toDto(submission, now),
                issuedTokens != null ? issuedTokens.accessToken() : null,
                issuedTokens != null ? issuedTokens.refreshToken() : null
        );
    }

    @Transactional(readOnly = true)
    public Optional<IdCardSubmissionDto> getLatestStatus(UUID userId) {
        Instant now = Instant.now();
        return submissionRepository.findFirstByUserIdOrderBySubmittedAtDesc(userId)
                .map(s -> toDto(s, now));
    }

    public CancelIdCardResponseDto cancelSubmission(UUID userId, UUID submissionId) {
        IdCardSubmission submission = submissionRepository.findByIdAndUserIdForUpdate(submissionId, userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy hồ sơ thẻ sinh viên.", submissionId.toString()));

        if (submission.getStatus() == IdCardStatus.APPROVED) {
            return new CancelIdCardResponseDto(
                    "ALREADY_APPROVED",
                    authService.toAuthStudentDto(submission.getUser())
            );
        }

        if (submission.getStatus() == IdCardStatus.PENDING_24H) {
            minioStorageService.deleteObject(minioStorageService.getPrivateBucket(), submission.getObjectKey());
            submission.setStatus(IdCardStatus.CANCELLED);
            submissionRepository.save(submission);
            return new CancelIdCardResponseDto("CANCELLED", null);
        }

        if (submission.getStatus() == IdCardStatus.CANCELLED) {
            return new CancelIdCardResponseDto("CANCELLED", null);
        }

        throw ApiException.conflict("Hồ sơ đã có kết quả xử lý, không thể hủy.");
    }

    @Transactional(readOnly = true)
    public CapabilitiesDto getMyCapabilities(AuthenticatedUser principal) {
        if (principal == null) {
            return new CapabilitiesDto(false, IdCardStatus.NONE, false, false, true, null);
        }

        User user = userRepository.findById(principal.userId())
                .orElseThrow(() -> ApiException.unauthorized("Tài khoản không tồn tại hoặc phiên không hợp lệ."));
        Optional<IdCardSubmission> latest = submissionRepository.findFirstByUserIdOrderBySubmittedAtDesc(user.getId());
        IdCardStatus status = latest.map(IdCardSubmission::getStatus).orElse(IdCardStatus.NONE);
        IdCardSubmissionDto pendingDto = latest
                .filter(s -> s.getStatus() == IdCardStatus.PENDING_24H)
                .map(s -> toDto(s, Instant.now()))
                .orElse(null);

        boolean verified = user.isVerified();
        return new CapabilitiesDto(verified, status, verified, verified, true, pendingDto);
    }

    @Transactional(readOnly = true)
    public NextSemesterSettingsDto getNextSemesterSettings(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không hợp lệ."));
        List<String> codes = nextCourseRepository.findAllByUserIdOrderByIdAsc(user.getId()).stream()
                .map(link -> link.getCourse().getCode())
                .toList();
        return new NextSemesterSettingsDto(codes, user.isAutoNotifyNewMatches(), user.isNotifyFreebieMatches());
    }

    public NextSemesterSettingsDto updateNextSemesterSettings(UUID userId, NextSemesterSettingsDto request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không hợp lệ."));

        Set<String> normalizedCodes = new LinkedHashSet<>();
        for (String raw : request.courseCodes()) {
            String code = raw == null ? "" : raw.trim().toUpperCase(Locale.ROOT);
            if (!COURSE_CODE_PATTERN.matcher(code).matches()) {
                throw ApiException.validation(
                        "Danh sách mã môn học chứa giá trị không hợp lệ.",
                        Map.of("courseCodes", "Mã môn phải gồm 4-16 ký tự chữ hoặc số (VD: CO2003).")
                );
            }
            normalizedCodes.add(code);
        }

        nextCourseRepository.deleteAllByUserId(user.getId());
        nextCourseRepository.flush();

        List<UserNextSemesterCourse> links = new ArrayList<>();
        for (String code : normalizedCodes) {
            Course course = courseRepository.findById(code)
                    .orElseGet(() -> courseRepository.save(new Course(
                            code,
                            user.getUniversity(),
                            "Học phần " + code,
                            3,
                            "Kỳ 2 (2026–2027)",
                            30000,
                            70000,
                            45000
                    )));
            links.add(new UserNextSemesterCourse(user, course));
        }
        nextCourseRepository.saveAll(links);

        if (request.autoNotifyNewMatches() != null) {
            user.setAutoNotifyNewMatches(request.autoNotifyNewMatches());
        }
        if (request.notifyFreebieMatches() != null) {
            user.setNotifyFreebieMatches(request.notifyFreebieMatches());
        }
        userRepository.save(user);

        return new NextSemesterSettingsDto(
                List.copyOf(normalizedCodes),
                user.isAutoNotifyNewMatches(),
                user.isNotifyFreebieMatches()
        );
    }

    @Transactional(readOnly = true)
    public List<DevPendingIdCardDto> listPendingSubmissionsForDev() {
        Instant now = Instant.now();
        return submissionRepository.findAllByStatusOrderBySubmittedAtAsc(IdCardStatus.PENDING_24H).stream()
                .map(s -> new DevPendingIdCardDto(
                        toDto(s, now),
                        minioStorageService.presignGet(
                                minioStorageService.getPrivateBucket(),
                                s.getObjectKey(),
                                PRESIGN_EXPIRY_SECONDS
                        )
                ))
                .toList();
    }

    public IdCardSubmissionDto applyDevDecision(UUID submissionId, DevIdCardDecisionDto request) {
        IdCardSubmission submission = submissionRepository.findByIdForUpdate(submissionId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy hồ sơ thẻ sinh viên.", submissionId.toString()));

        if (submission.getStatus() == IdCardStatus.CANCELLED || submission.getStatus() == IdCardStatus.APPROVED) {
            throw ApiException.conflict("Không thể thay đổi trạng thái hồ sơ đã hoàn tất hoặc đã hủy.");
        }

        String decision = request.decision().trim().toUpperCase(Locale.ROOT);
        if (!"APPROVED".equals(decision) && !"REJECTED".equals(decision)) {
            throw ApiException.validation(
                    "Quyết định duyệt thẻ không hợp lệ.",
                    Map.of("decision", "Chỉ chấp nhận APPROVED hoặc REJECTED.")
            );
        }

        if ("APPROVED".equals(decision)) {
            submission.setStatus(IdCardStatus.APPROVED);
            submission.setRejectionReason(null);
            submission.setRejectionTipsJson(null);
            User user = submission.getUser();
            user.setVerified(true);
            userRepository.save(user);
        } else {
            String reason = (request.rejectionReason() == null || request.rejectionReason().isBlank())
                    ? "Ảnh thẻ bị lóa sáng hoặc không đọc rõ MSSV."
                    : request.rejectionReason().trim();
            submission.setStatus(IdCardStatus.REJECTED);
            submission.setRejectionReason(reason);
            submission.setRejectionTipsJson(serializeTips(DEFAULT_REJECTION_TIPS));
        }

        submission = submissionRepository.save(submission);
        return toDto(submission, Instant.now());
    }

    private User createUnverifiedUserForIdCard(University university, String mssv, String fullName) {
        String syntheticEmail = mssv.toLowerCase(Locale.ROOT) + "@" + university.getAllowedEmailDomain().toLowerCase(Locale.ROOT);
        User byMssv = userRepository.findByUniversityIdAndMssv(university.getId(), mssv).orElse(null);
        User byEmail = userRepository.findByEmailIgnoreCase(syntheticEmail).orElse(null);
        User existing = byMssv != null ? byMssv : byEmail;
        if (existing != null) {
            boolean isSameSyntheticUser = !existing.isVerified()
                    && existing.getEmail().equalsIgnoreCase(syntheticEmail)
                    && !submissionRepository.existsByUserIdAndStatus(existing.getId(), IdCardStatus.PENDING_24H);
            if (!isSameSyntheticUser) {
                throw ApiException.conflict("MSSV này đã có tài khoản trên hệ thống. Vui lòng đăng nhập trước khi gửi thẻ.");
            }
            existing.setFullName(fullName);
            return userRepository.save(existing);
        }
        String cohort = deriveCohort(mssv);
        return userRepository.save(new User(university, null, syntheticEmail, mssv, fullName, cohort, false));
    }

    private String deriveCohort(String mssv) {
        if (mssv.length() >= 2 && Character.isDigit(mssv.charAt(0)) && Character.isDigit(mssv.charAt(1))) {
            return "K" + mssv.substring(0, 2);
        }
        return "K24";
    }

    private IdCardSubmissionDto toDto(IdCardSubmission s, Instant now) {
        String remainingText = switch (s.getStatus()) {
            case APPROVED -> "Đã duyệt";
            case REJECTED -> "Cần chụp lại";
            case CANCELLED -> "Đã hủy";
            case NONE -> "";
            case PENDING_24H -> formatRemaining(now, s.getExpectedReviewBy());
        };
        String maskLabel = s.isAutoMaskApplied()
                ? "Đã che vùng nhạy cảm (CCCD/Ngày sinh)"
                : "Chưa bật che vùng nhạy cảm";
        return new IdCardSubmissionDto(
                s.getId(),
                s.getUniversity().getId(),
                s.getUniversity().getName(),
                s.getFullName(),
                s.getMssv(),
                s.getStatus(),
                s.getSubmittedAt(),
                s.getExpectedReviewBy(),
                remainingText,
                maskLabel,
                s.getRejectionReason(),
                deserializeTips(s.getRejectionTipsJson())
        );
    }

    private String formatRemaining(Instant now, Instant expectedReviewBy) {
        long minutes = Math.max(0, Duration.between(now, expectedReviewBy).toMinutes());
        long hours = minutes / 60;
        long remMinutes = minutes % 60;
        return String.format("~%02d:%02d", hours, remMinutes);
    }

    private String serializeTips(List<String> tips) {
        try {
            return objectMapper.writeValueAsString(tips);
        } catch (Exception ex) {
            return "[]";
        }
    }

    private List<String> deserializeTips(String json) {
        if (json == null || json.isBlank()) {
            return List.of();
        }
        try {
            return objectMapper.readValue(json, new TypeReference<>() {});
        } catch (Exception ex) {
            return List.of();
        }
    }
}
