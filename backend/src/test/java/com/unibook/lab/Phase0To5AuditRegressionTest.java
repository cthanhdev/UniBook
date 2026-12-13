package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.config.MinioConfig;
import com.unibook.lab.config.MinioProperties;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Favorite;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseAlertRepository;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.service.AuthService;
import com.unibook.lab.service.DiscoveryService;
import com.unibook.lab.service.FavoriteService;
import com.unibook.lab.service.MinioStorageService;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase0To5AuditRegressionTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private AuthService authService;

    @Autowired
    private FavoriteService favoriteService;

    @Autowired
    private DiscoveryService discoveryService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private CampusRepository campusRepository;

    @Autowired
    private ListingRepository listingRepository;

    @Autowired
    private FavoriteRepository favoriteRepository;

    @Autowired
    private CourseAlertRepository courseAlertRepository;

    @Autowired
    private CorsConfigurationSource corsConfigurationSource;

    @Test
    void unauthenticatedIdCardSubmitCannotTakeOverExistingMssv() throws Exception {
        mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Attacker",
                                  "mssv": "2210482",
                                  "maskedCardObjectKey": "id-cards/2026-12/%s.webp",
                                  "autoMaskApplied": true
                                }
                                """.formatted(UUID.randomUUID())))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));
    }

    @Test
    void otpFlowCannotTakeOverExistingStudentViaMssvFallback() throws Exception {
        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", "REGISTER",
                                "universityId", "hcmut",
                                "email", "attacker2499@hcmut.edu.vn",
                                "mssv", "2210482"
                        ))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));
    }

    @Test
    void revokedSessionAccessTokenIsRejectedImmediately() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        var sessionA = authService.createSessionForUser(minhAnh, "Session A");
        var sessionB = authService.createSessionForUser(minhAnh, "Session B");

        MvcResult sessionsRes = mockMvc.perform(get("/api/v1/auth/sessions")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + sessionA.accessToken()))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode sessions = objectMapper.readTree(sessionsRes.getResponse().getContentAsString());
        String sessionBId = null;
        for (JsonNode s : sessions) {
            if ("Session B".equals(s.get("deviceName").asText())) {
                sessionBId = s.get("sessionId").asText();
                break;
            }
        }
        assertThat(sessionBId).isNotNull();

        mockMvc.perform(delete("/api/v1/auth/sessions/" + sessionBId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + sessionA.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.revoked").value(true));

        // Revoked Session B accessToken must immediately return 401 AUTH_401_EXPIRED
        mockMvc.perform(get("/api/v1/me/favorites")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + sessionB.accessToken()))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        // Case-insensitive Bearer works for non-revoked Session A
        mockMvc.perform(get("/api/v1/auth/me")
                        .header(HttpHeaders.AUTHORIZATION, "bearer " + sessionA.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.startupState").value("AUTHENTICATED"));
    }

    @Test
    void otpFailedAttemptsAccumulateAcrossResendsAndTrigger429() throws Exception {
        String email = "2499801@hcmut.edu.vn";
        String firstSessionId = requestOtp("SIGN_IN", email, "2499801").get("otpSessionId").asText();

        for (int i = 0; i < 4; i++) {
            mockMvc.perform(post("/api/v1/auth/otp/verify")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(Map.of(
                                    "otpSessionId", firstSessionId,
                                    "otpCode", "999999",
                                    "deviceName", "Test"
                            ))))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));
        }

        // Requesting a fresh OTP must NOT reset prior 4 failures
        JsonNode second = requestOtp("SIGN_IN", email, "2499801");
        String secondSessionId = second.get("otpSessionId").asText();
        String wrongCode = "000000".equals(second.get("devOtpCode").asText()) ? "111111" : "000000";

        mockMvc.perform(get("/api/v1/auth/otp/lockout-status").param("email", email))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.locked").value(false))
                .andExpect(jsonPath("$.attemptsRemaining").value(1));

        // 5th total failure across challenges triggers 429 RATE_LIMIT_LOCKED
        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "otpSessionId", secondSessionId,
                                "otpCode", wrongCode,
                                "deviceName", "Test"
                        ))))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("RATE_LIMIT_LOCKED"));
    }

    @Test
    void idCardRejectsTraversalAndDuplicateKeysAndBlocksCancelledApprove() throws Exception {
        // Traversal object key -> 422 VALIDATION_ERROR
        mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Nguyễn Thị Bình",
                                  "mssv": "2499802",
                                  "maskedCardObjectKey": "../secret/victim.webp"
                                }
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.maskedCardObjectKey").isNotEmpty());

        String validKey = "id-cards/2026-12/" + UUID.randomUUID() + ".webp";
        MvcResult submitRes = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Nguyễn Thị Bình",
                                  "mssv": "2499802",
                                  "maskedCardObjectKey": "%s"
                                }
                                """.formatted(validKey)))
                .andExpect(status().isCreated())
                .andReturn();
        JsonNode submitJson = objectMapper.readTree(submitRes.getResponse().getContentAsString());
        String submissionId = submitJson.get("submission").get("submissionId").asText();
        String token = submitJson.get("accessToken").asText();

        // Duplicate object key from another student -> 409 CONFLICT
        mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Kẻ Xóa Trộm",
                                  "mssv": "2499803",
                                  "maskedCardObjectKey": "%s"
                                }
                                """.formatted(validKey)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        // Cancel submission, then Dev approve must return 409 CONFLICT
        mockMvc.perform(delete("/api/v1/verification/id-card/" + submissionId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("CANCELLED"));

        mockMvc.perform(post("/api/v1/dev/verification/id-card/" + submissionId + "/decision")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"decision\":\"APPROVED\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));
    }

    @Test
    void minioPublicPresignWithEmulatorHostWorksOfflineWithoutNetworkCall() {
        MinioProperties props = new MinioProperties();
        props.setInternalEndpoint("http://localhost:9000");
        props.setPublicEndpoint("http://10.0.2.2:9000");
        props.setRegion("us-east-1");
        MinioConfig cfg = new MinioConfig();
        MinioStorageService storage = new MinioStorageService(
                cfg.internalMinioClient(props),
                cfg.publicMinioClient(props),
                props
        );

        String url = storage.presignPut("unibook-private", "id-cards/2026-12/emulator.webp", 300);
        assertThat(url).startsWith("http://10.0.2.2:9000/unibook-private/id-cards/2026-12/emulator.webp");
        assertThat(url).contains("X-Amz-Signature=");
    }

    @Test
    void globalExceptionHandlerAndCorsPatternsWorkCleanly() throws Exception {
        mockMvc.perform(get("/api/v1/listings/not-a-uuid"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.listingId").isNotEmpty());

        mockMvc.perform(get("/api/v1/listings/alternatives"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.courseCode").isNotEmpty());

        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String token = authService.createSessionForUser(minhAnh, "404 Check").accessToken();

        mockMvc.perform(get("/api/v1/does-not-exist"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(get("/api/v1/does-not-exist")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"));

        mockMvc.perform(post("/api/v1/universities"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.code").value("METHOD_NOT_ALLOWED"));

        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.TEXT_PLAIN)
                        .content("plain text"))
                .andExpect(status().isUnsupportedMediaType())
                .andExpect(jsonPath("$.code").value("UNSUPPORTED_MEDIA_TYPE"));

        CorsConfiguration corsConfig = corsConfigurationSource.getCorsConfiguration(
                new org.springframework.mock.web.MockHttpServletRequest("OPTIONS", "/api/v1/universities")
        );
        assertThat(corsConfig).isNotNull();
        assertThat(corsConfig.getAllowedOriginPatterns()).contains("http://localhost:*");
        assertThat(corsConfig.checkOrigin("http://localhost:54321")).isEqualTo("http://localhost:54321");

        mockMvc.perform(options("/api/v1/universities")
                        .header(HttpHeaders.ORIGIN, "http://localhost:54321")
                        .header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
                .andExpect(status().isOk())
                .andExpect(header().string(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN, "http://localhost:54321"));
    }

    @Test
    void concurrentFavoritesAndAlertsAreIdempotentUnderParallelLoad() throws Exception {
        User baoNgoc = userRepository.findByEmailIgnoreCase("baongoc@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        Listing target = listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.ACTIVE && "CO2003".equals(l.getCourseCode()))
                .findFirst()
                .orElseThrow();

        ExecutorService pool = Executors.newFixedThreadPool(4);
        try {
            CountDownLatch startFav = new CountDownLatch(1);
            List<Future<?>> favFutures = new ArrayList<>();
            for (int i = 0; i < 4; i++) {
                favFutures.add(pool.submit(() -> {
                    startFav.await();
                    return favoriteService.addFavorite(baoNgoc.getId(), target.getId());
                }));
            }
            startFav.countDown();
            for (Future<?> f : favFutures) {
                f.get();
            }
            assertThat(favoriteRepository.existsByUserIdAndListingId(baoNgoc.getId(), target.getId())).isTrue();

            CountDownLatch startAlert = new CountDownLatch(1);
            List<Future<?>> alertFutures = new ArrayList<>();
            for (int i = 0; i < 4; i++) {
                alertFutures.add(pool.submit(() -> {
                    startAlert.await();
                    return discoveryService.subscribeCourseAlert(quocHuy.getId(), "EE3099");
                }));
            }
            startAlert.countDown();
            for (Future<?> f : alertFutures) {
                f.get();
            }
            assertThat(courseAlertRepository.existsByUserIdAndCourseCode(quocHuy.getId(), "EE3099")).isTrue();
        } finally {
            pool.shutdownNow();
            favoriteService.removeFavorite(baoNgoc.getId(), target.getId());
            discoveryService.unsubscribeCourseAlert(quocHuy.getId(), "EE3099");
        }
    }

    @Test
    void bookDetailEnforcesHiddenDraftVisibilityAndSearchEscapesWildcards() throws Exception {
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();

        String ownerToken = authService.createSessionForUser(quocHuy, "Owner").accessToken();
        String otherToken = authService.createSessionForUser(minhAnh, "Other").accessToken();

        Listing draftListing = listingRepository.save(new Listing(
                quocHuy, cs1, "CO2003", "Nháp riêng tư", "Draft", "NXB", "CSE", "blue",
                ListingMode.SELL, 40000, null, null, 0, 90, "Draft",
                "Chưa viết", "[]", null, "[]", ListingStatus.DRAFT
        ));
        Listing hiddenListing = listingRepository.save(new Listing(
                quocHuy, cs1, "CO2003", "Tin bị ẩn", "Hidden", "NXB", "CSE", "blue",
                ListingMode.SELL, 40000, null, null, 0, 90, "Hidden",
                "Chưa viết", "[]", null, "[]", ListingStatus.ACTIVE
        ));
        hiddenListing.setHidden(true);
        hiddenListing = listingRepository.save(hiddenListing);

        Listing activeCo2003 = listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.ACTIVE && "CO2003".equals(l.getCourseCode()))
                .findFirst()
                .orElseThrow();
        Instant originalUpdatedAt = activeCo2003.getUpdatedAt();

        try {
            // Other user cannot view hidden listing or favorite DRAFT/hidden listings
            mockMvc.perform(get("/api/v1/listings/{id}", hiddenListing.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken))
                    .andExpect(status().isNotFound());

            mockMvc.perform(put("/api/v1/favorites/{id}", draftListing.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken))
                    .andExpect(status().isNotFound());

            mockMvc.perform(put("/api/v1/favorites/{id}", hiddenListing.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken))
                    .andExpect(status().isNotFound());

            // Owner viewing own DRAFT sees status=DRAFT and viewsCount stays 0
            mockMvc.perform(get("/api/v1/listings/{id}", draftListing.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.status").value("DRAFT"))
                    .andExpect(jsonPath("$.viewsCount").value(0));

            // Viewing ACTIVE listing increments viewsCount without mutating updatedAt
            mockMvc.perform(get("/api/v1/listings/{id}", activeCo2003.getId()))
                    .andExpect(status().isOk());
            Listing reloaded = listingRepository.findById(activeCo2003.getId()).orElseThrow();
            assertThat(reloaded.getUpdatedAt()).isEqualTo(originalUpdatedAt);

            // SQL LIKE wildcard `%` in query must return 0 matches instead of matching all books
            mockMvc.perform(get("/api/v1/listings/search/count").param("q", "%"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.count").value(0));

            // Unknown campus feed must scope nextSemesterMatchCount to 0
            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "new_campus"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.nextSemesterMatchCount").value(0));
        } finally {
            listingRepository.deleteById(draftListing.getId());
            listingRepository.deleteById(hiddenListing.getId());
        }
    }

    private JsonNode requestOtp(String mode, String email, String mssv) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", mode,
                                "universityId", "hcmut",
                                "email", email,
                                "mssv", mssv
                        ))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString());
    }
}
