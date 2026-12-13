package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.OtpChallenge;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.OtpChallengeRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.seed.DataSeeder;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase2AuthOtpJwtTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private DataSeeder dataSeeder;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private UserNextSemesterCourseRepository userNextSemesterCourseRepository;

    @Autowired
    private OtpChallengeRepository otpChallengeRepository;

    @Test
    void dataSeederSeedsThreeSampleStudentsAndCoursesIdempotently() {
        dataSeeder.run(new DefaultApplicationArguments());

        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        User baoNgoc = userRepository.findByEmailIgnoreCase("baongoc@hcmut.edu.vn").orElseThrow();

        assertThat(minhAnh.isVerified()).isTrue();
        assertThat(minhAnh.getCohort()).isEqualTo("K22");
        assertThat(quocHuy.isVerified()).isTrue();
        assertThat(quocHuy.getCohort()).isEqualTo("K21");
        assertThat(baoNgoc.isVerified()).isFalse();
        assertThat(baoNgoc.getCohort()).isEqualTo("K23");
        assertThat(userNextSemesterCourseRepository.findAllByUserIdOrderByIdAsc(minhAnh.getId()))
                .extracting(c -> c.getCourse().getCode())
                .containsExactly("CO2003", "MT2013", "MT1005");
    }

    @Test
    void requestOtpRejectsInvalidDomainShortMssvAndUnknownUniversity() throws Exception {
        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", "REGISTER",
                                "universityId", "hcmut",
                                "email", "student@gmail.com",
                                "mssv", "123"
                        ))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.email").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.mssv").isNotEmpty());

        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", "REGISTER",
                                "universityId", "unknown-uni",
                                "email", "2410001@hcmut.edu.vn",
                                "mssv", "2410001"
                        ))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                .andExpect(jsonPath("$.resourceId").value("unknown-uni"));
    }

    @Test
    void otpVerifyBootstrapMeAndPreferencesPatchFlow() throws Exception {
        // Unauthenticated /auth/me -> FIRST_LAUNCH
        mockMvc.perform(get("/api/v1/auth/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.startupState").value("FIRST_LAUNCH"))
                .andExpect(jsonPath("$.isVerifiedStudent").value(false))
                .andExpect(jsonPath("$.campusName").isEmpty());

        // Malformed Bearer token -> 401 AUTH_401_EXPIRED
        mockMvc.perform(get("/api/v1/auth/me")
                        .header("Authorization", "Bearer invalid.jwt.token"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        // Protected endpoint without token -> 401 AUTH_401_EXPIRED
        mockMvc.perform(patch("/api/v1/students/me/preferences")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"hasCompletedOnboarding\":true}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        JsonNode challenge = requestOtp("REGISTER", "2410002@hcmut.edu.vn", "2410002");
        String otpSessionId = challenge.get("otpSessionId").asText();
        String devOtpCode = challenge.get("devOtpCode").asText();
        assertThat(devOtpCode).matches("\\d{6}");

        JsonNode tokens = verifyOtp("/api/v1/auth/otp/verify", otpSessionId, devOtpCode, "Pixel 8");
        String accessToken = tokens.get("accessToken").asText();
        assertThat(tokens.get("refreshToken").asText()).isNotBlank();
        assertThat(tokens.get("student").get("isVerified").asBoolean()).isTrue();
        assertThat(tokens.get("student").get("universityId").asText()).isEqualTo("hcmut");

        mockMvc.perform(get("/api/v1/auth/me")
                        .header("Authorization", "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.startupState").value("AUTHENTICATED"))
                .andExpect(jsonPath("$.hasCompletedOnboarding").value(false))
                .andExpect(jsonPath("$.isVerifiedStudent").value(true))
                .andExpect(jsonPath("$.isIdCardPending24h").value(false));

        mockMvc.perform(patch("/api/v1/students/me/preferences")
                        .header("Authorization", "Bearer " + accessToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "hasCompletedOnboarding", true,
                                "notificationPermissionGranted", true,
                                "preferredCampusId", "cs1"
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.startupState").value("AUTHENTICATED"))
                .andExpect(jsonPath("$.hasCompletedOnboarding").value(true))
                .andExpect(jsonPath("$.notificationPermissionGranted").value(true))
                .andExpect(jsonPath("$.campusName").value("Cơ sở 1 — Lý Thường Kiệt"));
    }

    @Test
    void fiveWrongOtpAttemptsTrigger429LockoutAndLockoutStatus() throws Exception {
        String email = "2410003@hcmut.edu.vn";
        JsonNode challenge = requestOtp("SIGN_IN", email, "2410003");
        String otpSessionId = challenge.get("otpSessionId").asText();
        String wrongCode = "000000".equals(challenge.get("devOtpCode").asText()) ? "111111" : "000000";

        for (int attempt = 1; attempt <= 4; attempt++) {
            mockMvc.perform(post("/api/v1/auth/otp/verify")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(Map.of(
                                    "otpSessionId", otpSessionId,
                                    "otpCode", wrongCode,
                                    "deviceName", "Emulator"
                            ))))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                    .andExpect(jsonPath("$.fieldErrors.otpCode").isNotEmpty());
        }

        // 5th wrong attempt -> 429 RATE_LIMIT_LOCKED
        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", otpSessionId,
                                "otpCode", wrongCode,
                                "deviceName", "Emulator"
                        ))))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("RATE_LIMIT_LOCKED"))
                .andExpect(jsonPath("$.retryAfterSeconds").value(900));

        mockMvc.perform(get("/api/v1/auth/otp/lockout-status")
                        .param("email", email))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.locked").value(true))
                .andExpect(jsonPath("$.attemptsRemaining").value(0))
                .andExpect(jsonPath("$.retryAfterSeconds").isNumber());

        // Subsequent OTP request while locked -> 429
        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", "SIGN_IN",
                                "universityId", "hcmut",
                                "email", email,
                                "mssv", "2410003"
                        ))))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("RATE_LIMIT_LOCKED"));
    }

    @Test
    void deleteOtpInvalidatesChallengeAndNewOtpInvalidatesPreviousRb08() throws Exception {
        String email = "2410004@hcmut.edu.vn";
        JsonNode firstChallenge = requestOtp("REGISTER", email, "2410004");
        String firstSessionId = firstChallenge.get("otpSessionId").asText();
        String firstCode = firstChallenge.get("devOtpCode").asText();

        mockMvc.perform(delete("/api/v1/auth/otp/" + firstSessionId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.invalidated").value(true));

        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", firstSessionId,
                                "otpCode", firstCode,
                                "deviceName", "Emulator"
                        ))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.otpCode").isNotEmpty());

        // RB-08: requesting another OTP invalidates prior unused challenge
        JsonNode secondChallenge = requestOtp("REGISTER", email, "2410004");
        String secondSessionId = secondChallenge.get("otpSessionId").asText();
        String secondCode = secondChallenge.get("devOtpCode").asText();

        JsonNode thirdChallenge = requestOtp("REGISTER", email, "2410004");
        String thirdSessionId = thirdChallenge.get("otpSessionId").asText();
        String thirdCode = thirdChallenge.get("devOtpCode").asText();

        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", secondSessionId,
                                "otpCode", secondCode,
                                "deviceName", "Emulator"
                        ))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.otpCode").isNotEmpty());

        // Expired challenge also fails with 422
        OtpChallenge entity = otpChallengeRepository.findById(UUID.fromString(thirdSessionId)).orElseThrow();
        entity.setExpiresAt(Instant.now().minusSeconds(10));
        otpChallengeRepository.save(entity);

        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", thirdSessionId,
                                "otpCode", thirdCode,
                                "deviceName", "Emulator"
                        ))))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.otpCode").isNotEmpty());
    }

    @Test
    void refreshRotationReauthAndMultiDeviceSessionRevocation() throws Exception {
        String email = "2410005@hcmut.edu.vn";

        // Login Device A
        JsonNode challengeA = requestOtp("SIGN_IN", email, "2410005");
        JsonNode tokensA = verifyOtp(
                "/api/v1/auth/otp/verify",
                challengeA.get("otpSessionId").asText(),
                challengeA.get("devOtpCode").asText(),
                "Device A"
        );
        String refreshA = tokensA.get("refreshToken").asText();

        // Refresh rotation on Device A
        MvcResult refreshResult = mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("refreshToken", refreshA))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty())
                .andReturn();
        JsonNode rotatedA = objectMapper.readTree(refreshResult.getResponse().getContentAsString());
        String rotatedRefreshA = rotatedA.get("refreshToken").asText();
        assertThat(rotatedRefreshA).isNotEqualTo(refreshA);

        // Old refresh token is no longer valid
        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("refreshToken", refreshA))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        // Reauthenticate in place (Device B) even if client sends an expired Bearer header
        JsonNode challengeB = requestOtp("REAUTH", email, "2410005");
        MvcResult reauthResult = mockMvc.perform(post("/api/v1/auth/reauth")
                        .header("Authorization", "Bearer expired.or.bad.token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", challengeB.get("otpSessionId").asText(),
                                "otpCode", challengeB.get("devOtpCode").asText(),
                                "deviceName", "Device B"
                        ))))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode tokensB = objectMapper.readTree(reauthResult.getResponse().getContentAsString());
        String accessB = tokensB.get("accessToken").asText();

        // Login Device C so we can test both single revoke and revoke others
        JsonNode challengeC = requestOtp("SIGN_IN", email, "2410005");
        JsonNode tokensC = verifyOtp(
                "/api/v1/auth/otp/verify",
                challengeC.get("otpSessionId").asText(),
                challengeC.get("devOtpCode").asText(),
                "Device C"
        );
        String refreshC = tokensC.get("refreshToken").asText();

        MvcResult sessionsResult = mockMvc.perform(get("/api/v1/auth/sessions")
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)))
                .andReturn();
        JsonNode sessions = objectMapper.readTree(sessionsResult.getResponse().getContentAsString());
        String sessionCId = null;
        for (JsonNode s : sessions) {
            if ("Device C".equals(s.get("deviceName").asText())) {
                sessionCId = s.get("sessionId").asText();
                assertThat(s.get("isCurrent").asBoolean()).isFalse();
            } else if ("Device B".equals(s.get("deviceName").asText())) {
                assertThat(s.get("isCurrent").asBoolean()).isTrue();
            }
        }
        assertThat(sessionCId).isNotNull();

        // Revoke single session C
        mockMvc.perform(delete("/api/v1/auth/sessions/" + sessionCId)
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.revoked").value(true));

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("refreshToken", refreshC))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        // Revoking unknown session returns 404
        mockMvc.perform(delete("/api/v1/auth/sessions/" + UUID.randomUUID())
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"));

        // Revoke other sessions (revokes Device A, keeps Device B)
        mockMvc.perform(delete("/api/v1/auth/sessions/others")
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.revokedCount").value(1));

        // Device A refresh token is now rejected with 401 AUTH_401_EXPIRED
        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("refreshToken", rotatedRefreshA))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        // Device B remains the sole active session
        mockMvc.perform(get("/api/v1/auth/sessions")
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].deviceName").value("Device B"))
                .andExpect(jsonPath("$[0].isCurrent").value(true));

        // Logout revokes Device B session for both access and refresh tokens
        mockMvc.perform(post("/api/v1/auth/logout")
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.loggedOut").value(true));

        mockMvc.perform(get("/api/v1/auth/sessions")
                        .header("Authorization", "Bearer " + accessB))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "refreshToken", tokensB.get("refreshToken").asText()
                        ))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));
    }

    private JsonNode requestOtp(String mode, String email, String mssv) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", mode,
                                "universityId", "hcmut",
                                "email", email,
                                "mssv", mssv
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.otpSessionId").isNotEmpty())
                .andExpect(jsonPath("$.expiresInSeconds").value(300))
                .andExpect(jsonPath("$.resendCooldownSeconds").value(119))
                .andExpect(jsonPath("$.attemptsRemaining").value(5))
                .andExpect(jsonPath("$.devOtpCode").isNotEmpty())
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString());
    }

    private JsonNode verifyOtp(String path, String otpSessionId, String otpCode, String deviceName) throws Exception {
        MvcResult result = mockMvc.perform(post(path)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", otpSessionId,
                                "otpCode", otpCode,
                                "deviceName", deviceName
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty())
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString());
    }
}
