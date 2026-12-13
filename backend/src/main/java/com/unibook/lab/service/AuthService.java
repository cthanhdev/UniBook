package com.unibook.lab.service;

import com.unibook.lab.dto.auth.AuthStudentDto;
import com.unibook.lab.dto.auth.AuthTokenResponseDto;
import com.unibook.lab.dto.auth.DeviceSessionDto;
import com.unibook.lab.dto.auth.LockoutStatusDto;
import com.unibook.lab.dto.auth.OtpChallengeResponseDto;
import com.unibook.lab.dto.auth.OtpRequestDto;
import com.unibook.lab.dto.auth.OtpVerifyRequestDto;
import com.unibook.lab.dto.auth.PreferencesPatchDto;
import com.unibook.lab.dto.auth.RefreshTokenRequestDto;
import com.unibook.lab.dto.auth.SessionBootstrapDto;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.IdCardStatus;
import com.unibook.lab.entity.OtpChallenge;
import com.unibook.lab.entity.OtpMode;
import com.unibook.lab.entity.University;
import com.unibook.lab.entity.User;
import com.unibook.lab.entity.UserSession;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.IdCardSubmissionRepository;
import com.unibook.lab.repository.OtpChallengeRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.repository.UserSessionRepository;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.security.JwtProperties;
import com.unibook.lab.security.JwtService;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Handles `.edu.vn` OTP challenges, 429 lockout enforcement, JWT + refresh token rotation,
 * session bootstrap (`/auth/me`), onboarding preferences, and multi-device session revocation.
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class AuthService {

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);
    private static final int OTP_TTL_SECONDS = 300;
    private static final int RESEND_COOLDOWN_SECONDS = 119;
    private static final int MAX_OTP_ATTEMPTS = 5;
    private static final int LOCKOUT_SECONDS = 900;
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$");
    private static final Pattern MSSV_PATTERN = Pattern.compile("^[A-Za-z0-9]{5,32}$");
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final UniversityRepository universityRepository;
    private final CampusRepository campusRepository;
    private final UserRepository userRepository;
    private final UserSessionRepository userSessionRepository;
    private final OtpChallengeRepository otpChallengeRepository;
    private final IdCardSubmissionRepository idCardSubmissionRepository;
    private final JwtService jwtService;
    private final JwtProperties jwtProperties;
    private final boolean exposeDevOtp;
    private final long otpResendCooldownSeconds;

    public AuthService(
            UniversityRepository universityRepository,
            CampusRepository campusRepository,
            UserRepository userRepository,
            UserSessionRepository userSessionRepository,
            OtpChallengeRepository otpChallengeRepository,
            IdCardSubmissionRepository idCardSubmissionRepository,
            JwtService jwtService,
            JwtProperties jwtProperties,
            @Value("${unibook.lab.expose-dev-otp:false}") boolean exposeDevOtp,
            @Value("${unibook.auth.otp-resend-cooldown-seconds:119}") long otpResendCooldownSeconds
    ) {
        this.universityRepository = universityRepository;
        this.campusRepository = campusRepository;
        this.userRepository = userRepository;
        this.userSessionRepository = userSessionRepository;
        this.otpChallengeRepository = otpChallengeRepository;
        this.idCardSubmissionRepository = idCardSubmissionRepository;
        this.jwtService = jwtService;
        this.jwtProperties = jwtProperties;
        this.exposeDevOtp = exposeDevOtp;
        this.otpResendCooldownSeconds = Math.max(0, otpResendCooldownSeconds);
    }

    public OtpChallengeResponseDto requestOtp(OtpRequestDto request) {
        String universityId = request.universityId().trim();
        String email = request.email().trim().toLowerCase(Locale.ROOT);
        String mssv = request.mssv().trim();

        University university = universityRepository.findById(universityId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy trường đại học.", universityId));

        Map<String, String> fieldErrors = new LinkedHashMap<>();
        if (!university.isSupported()) {
            fieldErrors.put("universityId", "Trường đại học hiện chưa được hỗ trợ.");
        }

        String allowedDomain = university.getAllowedEmailDomain().toLowerCase(Locale.ROOT);
        if (!EMAIL_PATTERN.matcher(email).matches() || !email.endsWith("@" + allowedDomain)) {
            fieldErrors.put(
                    "email",
                    "Email phải có đuôi @" + university.getAllowedEmailDomain()
                            + " của " + university.getShortCode() + "."
            );
        }

        if (!MSSV_PATTERN.matcher(mssv).matches()) {
            fieldErrors.put("mssv", "MSSV cần ít nhất 5 ký tự chữ hoặc số hợp lệ.");
        }

        if (!fieldErrors.isEmpty()) {
            throw ApiException.validation("Thông tin xác thực chưa hợp lệ.", fieldErrors);
        }

        String syntheticEmail = mssv.toLowerCase(Locale.ROOT) + "@" + allowedDomain;
        userRepository.findByUniversityIdAndMssv(university.getId(), mssv)
                .filter(existing -> !existing.getEmail().equalsIgnoreCase(email))
                .filter(existing -> existing.isVerified() || !existing.getEmail().equalsIgnoreCase(syntheticEmail))
                .ifPresent(existing -> {
                    throw ApiException.conflict("MSSV này đã được liên kết với một email sinh viên khác.");
                });

        Instant now = Instant.now();
        ensureNotLocked(email, now);
        enforceResendCooldown(email, now);

        otpChallengeRepository.invalidateActiveChallengesByEmail(email);

        String otpCode = String.format("%06d", SECURE_RANDOM.nextInt(1_000_000));
        OtpChallenge challenge = new OtpChallenge(
                request.mode(),
                university.getId(),
                email,
                mssv,
                otpCode,
                now.plusSeconds(OTP_TTL_SECONDS)
        );
        challenge = otpChallengeRepository.save(challenge);
        if (exposeDevOtp) {
            log.debug("[LAB OTP] email={} code={}", email, otpCode);
        }

        int reportedCooldown = otpResendCooldownSeconds > 0
                ? (int) otpResendCooldownSeconds
                : RESEND_COOLDOWN_SECONDS;

        return new OtpChallengeResponseDto(
                challenge.getId(),
                email,
                OTP_TTL_SECONDS,
                reportedCooldown,
                MAX_OTP_ATTEMPTS,
                exposeDevOtp ? otpCode : null
        );
    }

    @Transactional(readOnly = true, noRollbackFor = ApiException.class)
    public User requireVerifiedUser(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Tài khoản không tồn tại hoặc phiên không hợp lệ."));
        if (!user.isVerified()) {
            throw ApiException.forbidden("Tài khoản sinh viên chưa xác minh danh tính.");
        }
        return user;
    }

    public AuthTokenResponseDto createSessionForUser(User user, String rawDeviceName) {
        User managedUser = userRepository.findById(user.getId()).orElse(user);
        Instant now = Instant.now();
        String rawRefreshToken = generateOpaqueRefreshToken();
        String deviceName = (rawDeviceName == null || rawDeviceName.isBlank())
                ? "Unknown Device"
                : rawDeviceName.trim();

        UserSession session = new UserSession(
                managedUser,
                hashToken(rawRefreshToken),
                deviceName,
                now,
                now.plus(jwtProperties.getRefreshTokenDays(), ChronoUnit.DAYS)
        );
        session = userSessionRepository.save(session);

        String accessToken = jwtService.issueAccessToken(
                managedUser.getId(),
                session.getId(),
                managedUser.getEmail(),
                managedUser.isVerified()
        );
        return new AuthTokenResponseDto(accessToken, rawRefreshToken, toAuthStudentDto(managedUser));
    }

    public AuthTokenResponseDto verifyOtp(OtpVerifyRequestDto request) {
        return completeOtpVerification(request, false);
    }

    public AuthTokenResponseDto reauthenticateInPlace(OtpVerifyRequestDto request) {
        return completeOtpVerification(request, true);
    }

    public Map<String, Boolean> invalidateOtp(UUID otpSessionId) {
        otpChallengeRepository.findById(otpSessionId).ifPresent(challenge -> {
            if (!challenge.isInvalidated()) {
                challenge.setInvalidated(true);
                otpChallengeRepository.save(challenge);
            }
        });
        return Map.of("invalidated", true);
    }

    @Transactional(readOnly = true)
    public LockoutStatusDto getLockoutStatus(String email) {
        String normalizedEmail = email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
        if (normalizedEmail.isEmpty()) {
            return new LockoutStatusDto(false, 0, MAX_OTP_ATTEMPTS);
        }

        Instant now = Instant.now();
        return otpChallengeRepository.findFirstByEmailIgnoreCaseAndLockedUntilAfterOrderByCreatedAtDesc(normalizedEmail, now)
                .map(locked -> {
                    long retryAfter = Math.max(1, Duration.between(now, locked.getLockedUntil()).getSeconds());
                    return new LockoutStatusDto(true, retryAfter, 0);
                })
                .orElseGet(() -> {
                    int recentFailures = countRecentFailedAttempts(normalizedEmail, now);
                    int remaining = Math.max(0, MAX_OTP_ATTEMPTS - recentFailures);
                    return new LockoutStatusDto(false, 0, remaining);
                });
    }

    public AuthTokenResponseDto refresh(RefreshTokenRequestDto request) {
        String tokenHash = hashToken(request.refreshToken().trim());
        Instant now = Instant.now();

        UserSession session = userSessionRepository.findByRefreshTokenHashForUpdate(tokenHash)
                .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không tồn tại hoặc đã hết hạn."));

        if (session.getRevokedAt() != null || !session.getExpiresAt().isAfter(now)) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc bị thu hồi.");
        }

        String newRawRefreshToken = generateOpaqueRefreshToken();
        session.setRefreshTokenHash(hashToken(newRawRefreshToken));
        session.setLastActiveAt(now);
        session.setExpiresAt(now.plus(jwtProperties.getRefreshTokenDays(), ChronoUnit.DAYS));
        session = userSessionRepository.save(session);

        User user = session.getUser();
        String accessToken = jwtService.issueAccessToken(
                user.getId(),
                session.getId(),
                user.getEmail(),
                user.isVerified()
        );
        return new AuthTokenResponseDto(accessToken, newRawRefreshToken, toAuthStudentDto(user));
    }

    @Transactional(readOnly = true)
    public SessionBootstrapDto getBootstrapMe(AuthenticatedUser principal) {
        if (principal == null) {
            return new SessionBootstrapDto("FIRST_LAUNCH", false, false, false, false, null);
        }
        User user = userRepository.findById(principal.userId())
                .orElseThrow(() -> ApiException.unauthorized("Tài khoản không tồn tại hoặc phiên không hợp lệ."));
        return toSessionBootstrapDto(user);
    }

    public SessionBootstrapDto updatePreferences(UUID userId, PreferencesPatchDto request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tài khoản sinh viên.", userId.toString()));
        if (request == null) {
            return toSessionBootstrapDto(user);
        }

        if (request.hasCompletedOnboarding() != null) {
            user.setHasCompletedOnboarding(request.hasCompletedOnboarding());
        }
        if (request.notificationPermissionGranted() != null) {
            user.setNotificationPermissionGranted(request.notificationPermissionGranted());
        }
        if (request.preferredCampusId() != null && !request.preferredCampusId().isBlank()) {
            String campusId = request.preferredCampusId().trim();
            Campus campus = campusRepository.findById(campusId)
                    .orElseThrow(() -> ApiException.notFound("Không tìm thấy cơ sở.", campusId));
            if (!campus.getUniversity().getId().equals(user.getUniversity().getId())) {
                throw ApiException.validation(
                        "Cơ sở không thuộc trường đại học của bạn.",
                        Map.of("preferredCampusId", "Cơ sở không thuộc trường đại học của bạn.")
                );
            }
            user.setPreferredCampus(campus);
        }

        user = userRepository.save(user);
        return toSessionBootstrapDto(user);
    }

    @Transactional(readOnly = true)
    public List<DeviceSessionDto> getSessions(UUID userId, UUID currentSessionId) {
        Instant now = Instant.now();
        return userSessionRepository
                .findAllByUserIdAndRevokedAtIsNullAndExpiresAtAfterOrderByLastActiveAtDesc(userId, now)
                .stream()
                .map(session -> new DeviceSessionDto(
                        session.getId(),
                        session.getDeviceName(),
                        session.getLastActiveAt(),
                        session.getId().equals(currentSessionId)
                ))
                .toList();
    }

    public Map<String, Boolean> logout(UUID userId, UUID sessionId) {
        if (sessionId == null) {
            return Map.of("loggedOut", true);
        }
        userSessionRepository.findByIdAndUserId(sessionId, userId).ifPresent(session -> {
            if (session.getRevokedAt() == null) {
                session.setRevokedAt(Instant.now());
                userSessionRepository.save(session);
            }
        });
        return Map.of("loggedOut", true);
    }

    public Map<String, Boolean> revokeSession(UUID userId, UUID sessionId) {
        UserSession session = userSessionRepository.findByIdAndUserId(sessionId, userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy phiên đăng nhập.", sessionId.toString()));

        if (session.getRevokedAt() == null) {
            session.setRevokedAt(Instant.now());
            userSessionRepository.save(session);
        }
        return Map.of("revoked", true);
    }

    public Map<String, Integer> revokeOtherSessions(UUID userId, UUID currentSessionId) {
        int revokedCount = userSessionRepository.revokeOtherSessions(userId, currentSessionId, Instant.now());
        return Map.of("revokedCount", revokedCount);
    }

    private AuthTokenResponseDto completeOtpVerification(OtpVerifyRequestDto request, boolean reauthOnly) {
        OtpChallenge challenge = otpChallengeRepository.findByIdForUpdate(request.otpSessionId())
                .orElseThrow(() -> ApiException.validation(
                        "Phiên OTP không tồn tại hoặc đã hết hạn.",
                        Map.of("otpCode", "Mã OTP không hợp lệ hoặc phiên đã hết hạn.")
                ));

        if (reauthOnly && challenge.getMode() != OtpMode.REAUTH) {
            throw ApiException.validation(
                    "Phiên OTP không dành cho xác thực lại.",
                    Map.of("otpSessionId", "Phiên OTP này không thuộc luồng xác thực lại (REAUTH).")
            );
        }
        if (!reauthOnly && challenge.getMode() == OtpMode.REAUTH) {
            throw ApiException.validation(
                    "Vui lòng hoàn tất xác thực lại qua endpoint /auth/reauth.",
                    Map.of("otpSessionId", "Phiên OTP REAUTH chỉ dùng tại /api/v1/auth/reauth.")
            );
        }

        Instant now = Instant.now();
        ensureChallengeAndEmailNotLocked(challenge, now);

        if (challenge.isInvalidated() || challenge.getUsedAt() != null || !challenge.getExpiresAt().isAfter(now)) {
            throw ApiException.validation(
                    "Mã OTP đã hết hạn hoặc đã bị hủy hiệu lực.",
                    Map.of("otpCode", "Mã OTP đã hết hạn hoặc đã bị hủy hiệu lực. Vui lòng yêu cầu mã mới.")
            );
        }

        if (!challenge.getOtpCode().equals(request.otpCode().trim())) {
            int recentFailures = countRecentFailedAttempts(challenge.getEmail(), now) + 1;
            challenge.setFailedAttempts(challenge.getFailedAttempts() + 1);
            if (recentFailures >= MAX_OTP_ATTEMPTS) {
                challenge.setLockedUntil(now.plusSeconds(LOCKOUT_SECONDS));
                otpChallengeRepository.save(challenge);
                throw ApiException.rateLimited(
                        "Nhập sai OTP 5 lần liên tiếp. Tài khoản tạm khóa 15 phút.",
                        LOCKOUT_SECONDS
                );
            }
            otpChallengeRepository.save(challenge);
            int remaining = MAX_OTP_ATTEMPTS - recentFailures;
            String message = "Mã OTP chưa chính xác (còn " + remaining + " lần thử).";
            throw ApiException.validation(message, Map.of("otpCode", message));
        }

        challenge.setUsedAt(now);
        otpChallengeRepository.save(challenge);

        User user = upsertVerifiedUser(challenge);
        return createSessionForUser(user, request.deviceName());
    }

    private void enforceResendCooldown(String email, Instant now) {
        if (otpResendCooldownSeconds <= 0) {
            return;
        }
        otpChallengeRepository.findFirstByEmailIgnoreCaseOrderByCreatedAtDesc(email)
                .filter(latest -> latest.getUsedAt() == null)
                .ifPresent(latest -> {
                    Instant allowedAt = latest.getCreatedAt().plusSeconds(otpResendCooldownSeconds);
                    if (allowedAt.isAfter(now)) {
                        int retryAfter = (int) Math.max(1, Duration.between(now, allowedAt).getSeconds());
                        throw ApiException.rateLimited(
                                "Vui lòng chờ " + retryAfter + " giây trước khi yêu cầu mã OTP mới.",
                                retryAfter
                        );
                    }
                });
    }

    private int countRecentFailedAttempts(String email, Instant now) {
        Instant windowStart = now.minusSeconds(LOCKOUT_SECONDS);
        Instant lastUsed = otpChallengeRepository
                .findFirstByEmailIgnoreCaseAndUsedAtIsNotNullOrderByUsedAtDesc(email)
                .map(OtpChallenge::getUsedAt)
                .orElse(null);
        if (lastUsed != null && lastUsed.isAfter(windowStart)) {
            windowStart = lastUsed;
        }
        Instant lastExpiredLockout = otpChallengeRepository
                .findFirstByEmailIgnoreCaseAndLockedUntilNotNullOrderByLockedUntilDesc(email)
                .map(OtpChallenge::getLockedUntil)
                .filter(lockedUntil -> !lockedUntil.isAfter(now))
                .orElse(null);
        if (lastExpiredLockout != null && lastExpiredLockout.isAfter(windowStart)) {
            windowStart = lastExpiredLockout;
        }
        return otpChallengeRepository.sumUnusedFailedAttemptsSince(email, windowStart);
    }

    private void ensureNotLocked(String email, Instant now) {
        otpChallengeRepository.findFirstByEmailIgnoreCaseAndLockedUntilAfterOrderByCreatedAtDesc(email, now)
                .ifPresent(locked -> {
                    int retryAfter = (int) Math.max(1, Duration.between(now, locked.getLockedUntil()).getSeconds());
                    throw ApiException.rateLimited(
                            "Tài khoản đang tạm khóa xác thực OTP. Vui lòng thử lại sau.",
                            retryAfter
                    );
                });
    }

    private void ensureChallengeAndEmailNotLocked(OtpChallenge challenge, Instant now) {
        if (challenge.getLockedUntil() != null && challenge.getLockedUntil().isAfter(now)) {
            int retryAfter = (int) Math.max(1, Duration.between(now, challenge.getLockedUntil()).getSeconds());
            throw ApiException.rateLimited(
                    "Tài khoản đang tạm khóa xác thực OTP. Vui lòng thử lại sau.",
                    retryAfter
            );
        }
        ensureNotLocked(challenge.getEmail(), now);
    }

    private User upsertVerifiedUser(OtpChallenge challenge) {
        User existing = userRepository.findByEmailIgnoreCase(challenge.getEmail()).orElse(null);

        if (existing != null) {
            if (!existing.isVerified()) {
                existing.setVerified(true);
                return userRepository.save(existing);
            }
            return existing;
        }

        University university = universityRepository.findById(challenge.getUniversityId())
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy trường đại học.", challenge.getUniversityId()));
        String allowedDomain = university.getAllowedEmailDomain().toLowerCase(Locale.ROOT);
        String syntheticEmail = challenge.getMssv().toLowerCase(Locale.ROOT) + "@" + allowedDomain;

        User byMssv = userRepository.findByUniversityIdAndMssv(challenge.getUniversityId(), challenge.getMssv())
                .orElse(null);
        if (byMssv != null) {
            if (!byMssv.isVerified() && byMssv.getEmail().equalsIgnoreCase(syntheticEmail)) {
                byMssv.setEmail(challenge.getEmail());
                byMssv.setVerified(true);
                return userRepository.save(byMssv);
            }
            throw ApiException.conflict("MSSV này đã được liên kết với một email sinh viên khác.");
        }

        String mssv = challenge.getMssv();
        String cohort = deriveCohort(mssv);
        String fullName = "Sinh viên " + mssv;

        User created = new User(
                university,
                null,
                challenge.getEmail(),
                mssv,
                fullName,
                cohort,
                true
        );
        return userRepository.save(created);
    }

    private String deriveCohort(String mssv) {
        if (mssv.length() >= 2 && Character.isDigit(mssv.charAt(0)) && Character.isDigit(mssv.charAt(1))) {
            return "K" + mssv.substring(0, 2);
        }
        return "K24";
    }

    public AuthStudentDto toAuthStudentDto(User user) {
        University university = user.getUniversity();
        return new AuthStudentDto(
                user.getId(),
                user.getFullName(),
                user.getCohort(),
                university.getId(),
                university.getName(),
                user.getEmail(),
                user.getMssv(),
                user.isVerified()
        );
    }

    private SessionBootstrapDto toSessionBootstrapDto(User user) {
        String campusName = user.getPreferredCampus() != null ? user.getPreferredCampus().getFullName() : null;
        boolean pendingIdCard = idCardSubmissionRepository.existsByUserIdAndStatus(
                user.getId(),
                IdCardStatus.PENDING_24H
        );
        return new SessionBootstrapDto(
                "AUTHENTICATED",
                user.isHasCompletedOnboarding(),
                user.isVerified(),
                pendingIdCard,
                user.isNotificationPermissionGranted(),
                campusName
        );
    }

    private String generateOpaqueRefreshToken() {
        byte[] bytes = new byte[32];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private String hashToken(String rawToken) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hashed = digest.digest(rawToken.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hashed);
        } catch (NoSuchAlgorithmException ex) {
            throw new IllegalStateException("SHA-256 algorithm unavailable", ex);
        }
    }
}
