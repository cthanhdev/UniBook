package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.hamcrest.Matchers.hasSize;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.security.JwtService;
import com.unibook.lab.service.AuthService;
import com.unibook.lab.service.MinioStorageService;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase3IdCardVerificationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private AuthService authService;

    @Autowired
    private JwtService jwtService;

    @MockitoBean
    private MinioStorageService minioStorageService;

    @BeforeEach
    void setupMinioStubs() {
        when(minioStorageService.getPrivateBucket()).thenReturn("unibook-private");
        when(minioStorageService.getPublicBucket()).thenReturn("unibook-public");
        when(minioStorageService.presignPut(anyString(), anyString(), anyInt()))
                .thenAnswer(inv -> "http://localhost:9000/" + inv.getArgument(0) + "/" + inv.getArgument(1) + "?X-Amz-Signature=lab");
        when(minioStorageService.presignGet(anyString(), anyString(), anyInt()))
                .thenAnswer(inv -> "http://localhost:9000/" + inv.getArgument(0) + "/" + inv.getArgument(1) + "?X-Amz-Signature=get");
    }

    @Test
    void presignRejectsInvalidContentTypeAndAcceptsWebp() throws Exception {
        mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fileName":"card.pdf","contentType":"application/pdf"}
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.contentType").isNotEmpty());

        mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fileName":"card_front.webp","contentType":"image/webp"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.objectKey").isNotEmpty())
                .andExpect(jsonPath("$.uploadUrl").isNotEmpty())
                .andExpect(jsonPath("$.expiresInSeconds").value(300));
    }

    @Test
    void fullIdCardLifecycleWithDevRejectApproveGateAndCancelRace() throws Exception {
        // 1. Presign private URL
        MvcResult presignRes = mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"fileName":"front.webp","contentType":"image/webp"}
                                """))
                .andExpect(status().isOk())
                .andReturn();
        String objectKey = objectMapper.readTree(presignRes.getResponse().getContentAsString())
                .get("objectKey").asText();

        // 2. Submit ID card unauthenticated -> issues JWT with verified=false
        MvcResult submitRes = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Nguyễn Văn An",
                                  "mssv": "2419901",
                                  "maskedCardObjectKey": "%s",
                                  "autoMaskApplied": true,
                                  "deviceName": "Android Emulator"
                                }
                                """.formatted(objectKey)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.submission.status").value("PENDING_24H"))
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty())
                .andReturn();

        JsonNode submitJson = objectMapper.readTree(submitRes.getResponse().getContentAsString());
        String submissionId = submitJson.get("submission").get("submissionId").asText();
        String accessToken = submitJson.get("accessToken").asText();
        AuthenticatedUser principal = jwtService.parseAccessToken(accessToken);

        // 3. Before approval: /auth/me shows pending24h, /capabilities denies posting, requireVerifiedUser throws 403
        mockMvc.perform(get("/api/v1/auth/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isVerifiedStudent").value(false))
                .andExpect(jsonPath("$.isIdCardPending24h").value(true));

        mockMvc.perform(get("/api/v1/me/capabilities")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isVerified").value(false))
                .andExpect(jsonPath("$.canPostListing").value(false))
                .andExpect(jsonPath("$.idCardStatus").value("PENDING_24H"));

        assertThatThrownBy(() -> authService.requireVerifiedUser(principal.userId()))
                .isInstanceOf(ApiException.class)
                .extracting(ex -> ((ApiException) ex).getCode())
                .isEqualTo("AUTH_403_UNVERIFIED");

        // 4. Dev pending list includes previewUrl
        mockMvc.perform(get("/api/v1/dev/verification/id-card/pending"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].submission.submissionId").value(submissionId))
                .andExpect(jsonPath("$[0].previewUrl").isNotEmpty());

        // 5. Dev REJECT returns 3 tips
        mockMvc.perform(post("/api/v1/dev/verification/id-card/" + submissionId + "/decision")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"decision":"REJECTED","rejectionReason":"Ảnh lóa sáng"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("REJECTED"))
                .andExpect(jsonPath("$.rejectionTips", hasSize(3)));

        // 6. Dev APPROVE flips user.verified=true immediately for existing JWT
        mockMvc.perform(post("/api/v1/dev/verification/id-card/" + submissionId + "/decision")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"decision":"APPROVED"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("APPROVED"));

        mockMvc.perform(get("/api/v1/me/capabilities")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isVerified").value(true))
                .andExpect(jsonPath("$.canPostListing").value(true))
                .andExpect(jsonPath("$.idCardStatus").value("APPROVED"));

        assertThat(authService.requireVerifiedUser(principal.userId()).isVerified()).isTrue();

        // 7. Race condition guard: cancelling an already-approved submission returns ALREADY_APPROVED
        mockMvc.perform(delete("/api/v1/verification/id-card/" + submissionId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("ALREADY_APPROVED"))
                .andExpect(jsonPath("$.verifiedStudent.isVerified").value(true));
        verify(minioStorageService, never()).deleteObject(anyString(), eq(objectKey));
    }

    @Test
    void cancelPendingSubmissionDeletesMinioObjectAndNextSemesterSettingsValidate() throws Exception {
        String cancelKey = "id-cards/2026-12/cancel-me.webp";
        MvcResult submitRes = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Trần Minh Thư",
                                  "mssv": "2419902",
                                  "maskedCardObjectKey": "%s",
                                  "autoMaskApplied": false
                                }
                                """.formatted(cancelKey)))
                .andExpect(status().isCreated())
                .andReturn();
        JsonNode json = objectMapper.readTree(submitRes.getResponse().getContentAsString());
        UUID submissionId = UUID.fromString(json.get("submission").get("submissionId").asText());
        String token = json.get("accessToken").asText();

        mockMvc.perform(get("/api/v1/verification/id-card/status")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("PENDING_24H"));

        mockMvc.perform(delete("/api/v1/verification/id-card/" + submissionId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("CANCELLED"));
        verify(minioStorageService).deleteObject("unibook-private", cancelKey);

        // Next-semester courses validation + persistence
        mockMvc.perform(put("/api/v1/me/next-semester-courses")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"courseCodes":["@@"],"autoNotifyNewMatches":true,"notifyFreebieMatches":false}
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.courseCodes").isNotEmpty());

        mockMvc.perform(put("/api/v1/me/next-semester-courses")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"courseCodes":["co2003","MT2013","EE2001"],"autoNotifyNewMatches":true,"notifyFreebieMatches":false}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.courseCodes", hasSize(3)))
                .andExpect(jsonPath("$.courseCodes[0]").value("CO2003"))
                .andExpect(jsonPath("$.notifyFreebieMatches").value(false));

        mockMvc.perform(get("/api/v1/me/next-semester-courses")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.courseCodes", hasSize(3)));
    }

    @Test
    void submitIdCardHonorsIdempotencyKeyAcrossRetries() throws Exception {
        String key = "id-cards/2026-12/" + UUID.randomUUID() + ".webp";
        String idemKey = UUID.randomUUID().toString();
        String payload = """
                {
                  "universityId": "hcmut",
                  "fullName": "Trần Idempotency",
                  "mssv": "2419988",
                  "maskedCardObjectKey": "%s",
                  "autoMaskApplied": true,
                  "deviceName": "Test Device"
                }
                """.formatted(key);

        MvcResult first = mockMvc.perform(post("/api/v1/verification/id-card")
                        .header("Idempotency-Key", idemKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(payload))
                .andExpect(status().isCreated())
                .andReturn();
        String firstSubmissionId = objectMapper.readTree(first.getResponse().getContentAsString())
                .get("submission").get("submissionId").asText();
        String firstToken = objectMapper.readTree(first.getResponse().getContentAsString())
                .get("accessToken").asText();

        mockMvc.perform(post("/api/v1/verification/id-card")
                        .header("Idempotency-Key", idemKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(payload))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.submission.submissionId").value(firstSubmissionId));

        mockMvc.perform(delete("/api/v1/verification/id-card/" + firstSubmissionId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + firstToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("CANCELLED"));
    }

    @Test
    void anonymousIdCardUserCanSwitchToEduOtpAfterCancelAndResubmitAnonymouslyAfterReject() throws Exception {
        // Case A: Anonymous ID card -> Cancel -> Register with real .edu.vn OTP for same MSSV succeeds
        String mssvA = "2419955";
        String keyA = "id-cards/2026-12/" + UUID.randomUUID() + ".webp";
        MvcResult submitA = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Sinh Viên A",
                                  "mssv": "%s",
                                  "maskedCardObjectKey": "%s",
                                  "autoMaskApplied": true
                                }
                                """.formatted(mssvA, keyA)))
                .andExpect(status().isCreated())
                .andReturn();
        JsonNode jsonA = objectMapper.readTree(submitA.getResponse().getContentAsString());
        String subIdA = jsonA.get("submission").get("submissionId").asText();
        String tokenA = jsonA.get("accessToken").asText();

        mockMvc.perform(delete("/api/v1/verification/id-card/" + subIdA)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.outcome").value("CANCELLED"));

        MvcResult otpReq = mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "mode": "REGISTER",
                                  "universityId": "hcmut",
                                  "email": "sva.real@hcmut.edu.vn",
                                  "mssv": "%s"
                                }
                                """.formatted(mssvA)))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode otpJson = objectMapper.readTree(otpReq.getResponse().getContentAsString());

        mockMvc.perform(post("/api/v1/auth/otp/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "otpSessionId": "%s",
                                  "otpCode": "%s",
                                  "deviceName": "Test"
                                }
                                """.formatted(otpJson.get("otpSessionId").asText(), otpJson.get("devOtpCode").asText())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.student.email").value("sva.real@hcmut.edu.vn"))
                .andExpect(jsonPath("$.student.isVerified").value(true));

        // Case B: Anonymous ID card -> Dev REJECT -> Anonymous resubmit without JWT succeeds
        String mssvB = "2419966";
        String keyB1 = "id-cards/2026-12/" + UUID.randomUUID() + ".webp";
        MvcResult submitB1 = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Sinh Viên B",
                                  "mssv": "%s",
                                  "maskedCardObjectKey": "%s",
                                  "autoMaskApplied": true
                                }
                                """.formatted(mssvB, keyB1)))
                .andExpect(status().isCreated())
                .andReturn();
        String subIdB1 = objectMapper.readTree(submitB1.getResponse().getContentAsString())
                .get("submission").get("submissionId").asText();

        mockMvc.perform(post("/api/v1/dev/verification/id-card/" + subIdB1 + "/decision")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"decision\":\"REJECTED\",\"rejectionReason\":\"Mờ ảnh\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("REJECTED"));

        String keyB2 = "id-cards/2026-12/" + UUID.randomUUID() + ".webp";
        MvcResult submitB2 = mockMvc.perform(post("/api/v1/verification/id-card")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "universityId": "hcmut",
                                  "fullName": "Sinh Viên B",
                                  "mssv": "%s",
                                  "maskedCardObjectKey": "%s",
                                  "autoMaskApplied": true
                                }
                                """.formatted(mssvB, keyB2)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.submission.status").value("PENDING_24H"))
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andReturn();
        JsonNode jsonB2 = objectMapper.readTree(submitB2.getResponse().getContentAsString());
        mockMvc.perform(delete("/api/v1/verification/id-card/" + jsonB2.get("submission").get("submissionId").asText())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jsonB2.get("accessToken").asText()))
                .andExpect(status().isOk());
    }
}
