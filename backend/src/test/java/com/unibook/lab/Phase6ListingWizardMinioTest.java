package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.service.AuthService;
import com.unibook.lab.service.MinioStorageService;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.support.TransactionTemplate;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase6ListingWizardMinioTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private AuthService authService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private ListingRepository listingRepository;

    @Autowired
    private ListingImageRepository listingImageRepository;

    @Autowired
    private TransactionTemplate txTemplate;

    @MockitoSpyBean
    private MinioStorageService minioStorageService;

    @Test
    void priceGuideReturnsSeededCourseAndFallbackForNewCourseWithout404() throws Exception {
        mockMvc.perform(get("/api/v1/courses/mt1005/price-guide"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.courseCode").value("MT1005"))
                .andExpect(jsonPath("$.courseName").value("Giải tích 2"))
                .andExpect(jsonPath("$.minVnd").value(35000))
                .andExpect(jsonPath("$.maxVnd").value(65000))
                .andExpect(jsonPath("$.suggestedVnd").value(45000))
                .andExpect(jsonPath("$.demandCount", greaterThanOrEqualTo(1)));

        mockMvc.perform(get("/api/v1/courses/EE9999/price-guide"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.courseCode").value("EE9999"))
                .andExpect(jsonPath("$.minVnd").value(30000))
                .andExpect(jsonPath("$.maxVnd").value(70000))
                .andExpect(jsonPath("$.suggestedVnd").value(45000))
                .andExpect(jsonPath("$.demandCount").value(1));

        mockMvc.perform(get("/api/v1/courses/@@/price-guide"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.courseCode").isNotEmpty());
    }

    @Test
    void mediaPresignEnforcesAuth401Verified403AndFileValidation422() throws Exception {
        User baoNgoc = userRepository.findByEmailIgnoreCase("baongoc@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        String unverifiedToken = authService.createSessionForUser(baoNgoc, "Phase6 Unverified").accessToken();
        String verifiedToken = authService.createSessionForUser(quocHuy, "Phase6 Verified").accessToken();

        String validBody = objectMapper.writeValueAsString(Map.of(
                "files", List.of(
                        Map.of("fileName", "cover.webp", "contentType", "image/webp", "isCover", true),
                        Map.of("fileName", "hl_48.webp", "contentType", "image/webp", "isCover", false)
                )
        ));

        mockMvc.perform(post("/api/v1/media/listings/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(validBody))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(post("/api/v1/media/listings/presign")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + unverifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(validBody))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("AUTH_403_UNVERIFIED"));

        // Invalid MIME type -> 422
        mockMvc.perform(post("/api/v1/media/listings/presign")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"files":[{"fileName":"notes.pdf","contentType":"application/pdf","isCover":true}]}
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));

        // > 6 files -> 422
        mockMvc.perform(post("/api/v1/media/listings/presign")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"files":[
                                  {"fileName":"1.webp","contentType":"image/webp","isCover":true},
                                  {"fileName":"2.webp","contentType":"image/webp","isCover":false},
                                  {"fileName":"3.webp","contentType":"image/webp","isCover":false},
                                  {"fileName":"4.webp","contentType":"image/webp","isCover":false},
                                  {"fileName":"5.webp","contentType":"image/webp","isCover":false},
                                  {"fileName":"6.webp","contentType":"image/webp","isCover":false},
                                  {"fileName":"7.webp","contentType":"image/webp","isCover":false}
                                ]}
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.files").isNotEmpty());

        MvcResult res = mockMvc.perform(post("/api/v1/media/listings/presign")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(validBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(2)))
                .andExpect(jsonPath("$[0].expiresInSeconds").value(300))
                .andReturn();

        JsonNode arr = objectMapper.readTree(res.getResponse().getContentAsString());
        assertThat(arr.get(0).get("objectKey").asText())
                .matches("^listings/" + quocHuy.getId() + "/\\d{4}-\\d{2}/.*-cover\\.webp$");
        assertThat(arr.get(0).get("uploadUrl").asText()).contains("/unibook-public/");
        assertThat(arr.get(0).get("publicUrl").asText()).contains("/unibook-public/");
    }

    @Test
    void createListingEnforcesVerifiedGateValidationModesAndAppearsInFeed() throws Exception {
        User baoNgoc = userRepository.findByEmailIgnoreCase("baongoc@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        String unverifiedToken = authService.createSessionForUser(baoNgoc, "Phase6 Unverified").accessToken();
        String verifiedToken = authService.createSessionForUser(quocHuy, "Phase6 Verified").accessToken();
        String key1 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-cover.webp";

        // 1. Unverified user blocked with 403 AUTH_403_UNVERIFIED
        mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + unverifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(buildCreatePayload("SELL", "MT1005", "Sách Giải tích 2", 45000, "", 0, 90, key1)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("AUTH_403_UNVERIFIED"));

        // 2. SELL price < 1000 -> 422
        mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(buildCreatePayload("SELL", "MT1005", "Sách Giải tích 2", 500, "", 0, 90, key1)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.priceVnd").isNotEmpty());

        // 3. SWAP missing swapTargetCourse and out-of-range swapDeltaVnd -> 422
        mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(buildCreatePayload("SWAP", "MT1005", "Sách Giải tích 2", 0, "", 20000, 90, key1)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.swapTargetCourse").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.swapDeltaVnd").isNotEmpty());

        // 4. conditionPercent out of range & empty images -> 422
        mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "mode": "SELL",
                                  "courseCode": "MT1005",
                                  "title": "Sách Giải tích 2",
                                  "priceVnd": 45000,
                                  "conditionPercent": 40,
                                  "images": []
                                }
                                """))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.conditionPercent").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.images").isNotEmpty());

        UUID createdSellId = null;
        UUID createdFreebieId = null;
        try {
            String idemKey = UUID.randomUUID().toString();
            String sellPayload = buildCreatePayload(
                    "SELL", "MT1005", "Giáo trình Giải tích 2 — Phase 6 Test",
                    45000, "", 0, 92, key1);

            // 5. Valid SELL for MT1005 with Idempotency-Key -> 201 + autoMatchedStudentsCount >= 1
            MvcResult sellRes = mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                            .header("Idempotency-Key", idemKey)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(sellPayload))
                    .andExpect(status().isCreated())
                    .andExpect(jsonPath("$.listingId").isNotEmpty())
                    .andExpect(jsonPath("$.autoMatchedStudentsCount", greaterThanOrEqualTo(1)))
                    .andExpect(jsonPath("$.campusLabel").value("HCMUT • Cơ sở 1"))
                    .andReturn();

            createdSellId = UUID.fromString(
                    objectMapper.readTree(sellRes.getResponse().getContentAsString()).get("listingId").asText()
            );

            // Retrying exact same Idempotency-Key returns same listingId without creating duplicate
            mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                            .header("Idempotency-Key", idemKey)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(sellPayload))
                    .andExpect(status().isCreated())
                    .andExpect(jsonPath("$.listingId").value(createdSellId.toString()));

            // Reusing same Idempotency-Key with different payload -> 409 CONFLICT_409
            mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                            .header("Idempotency-Key", idemKey)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(buildCreatePayload(
                                    "SELL", "MT1005", "Tiêu đề khác",
                                    45000, "", 0, 92, key1)))
                    .andExpect(status().isConflict())
                    .andExpect(jsonPath("$.code").value("CONFLICT_409"));

            // Immediately visible in feed (with coverImageUrl) and detail, and matched by lowHighlight=true
            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "all"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items[*].id", hasItem(createdSellId.toString())))
                    .andExpect(jsonPath("$.items[?(@.id=='" + createdSellId + "')].coverImageUrl").isNotEmpty());

            mockMvc.perform(get("/api/v1/listings/search")
                            .param("campusId", "all")
                            .param("lowHighlight", "true"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items[*].id", hasItem(createdSellId.toString())));

            mockMvc.perform(get("/api/v1/listings/{id}", createdSellId))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.priceVnd").value(45000))
                    .andExpect(jsonPath("$.highlightPages", hasSize(1)));

            // 6. FREEBIE forces priceVnd = 0 even if client passes 50000
            String key2 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-free.webp";
            MvcResult freeRes = mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + verifiedToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(buildCreatePayload(
                                    "FREEBIE", "CO2007", "Tặng tài liệu Kiến trúc Máy tính",
                                    50000, "", 0, 88, key2)))
                    .andExpect(status().isCreated())
                    .andReturn();
            createdFreebieId = UUID.fromString(
                    objectMapper.readTree(freeRes.getResponse().getContentAsString()).get("listingId").asText()
            );

            mockMvc.perform(get("/api/v1/listings/{id}", createdFreebieId))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.mode").value("FREEBIE"))
                    .andExpect(jsonPath("$.priceVnd").value(0));
        } finally {
            deleteListingCascade(createdSellId);
            deleteListingCascade(createdFreebieId);
        }
    }

    @Test
    void patchListingEnforcesOwner403AndUpdatesFieldsAndImages() throws Exception {
        doNothing().when(minioStorageService).deleteObject(anyString(), anyString());

        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String ownerToken = authService.createSessionForUser(quocHuy, "Phase6 Owner").accessToken();
        String otherToken = authService.createSessionForUser(minhAnh, "Phase6 Other").accessToken();

        String key1 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-cover.webp";
        MvcResult createRes = mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(buildCreatePayload("SELL", "CO2003", "Sách CTDL trước sửa", 48000, "", 0, 90, key1)))
                .andExpect(status().isCreated())
                .andReturn();
        UUID listingId = UUID.fromString(
                objectMapper.readTree(createRes.getResponse().getContentAsString()).get("listingId").asText()
        );

        try {
            String newKey1 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-cover2.webp";
            String newKey2 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-hl.webp";
            String patchBody = objectMapper.writeValueAsString(Map.of(
                    "title", "Sách CTDL sau cập nhật",
                    "priceVnd", 42000,
                    "highlightTags", List.of("Chương 4 AVL"),
                    "images", List.of(
                            Map.of("objectKey", newKey1, "label", "Ảnh bìa mới", "isCover", true),
                            Map.of("objectKey", newKey2, "label", "Highlight Tr. 112", "isCover", false)
                    )
            ));

            // Non-owner cannot PATCH -> 403 AUTH_403_UNVERIFIED
            mockMvc.perform(patch("/api/v1/listings/{id}", listingId)
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(patchBody))
                    .andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.code").value("AUTH_403_UNVERIFIED"));

            // Owner PATCH succeeds with updated price, title, and replaced images without incrementing viewsCount
            mockMvc.perform(patch("/api/v1/listings/{id}", listingId)
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(patchBody))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.title").value("Sách CTDL sau cập nhật"))
                    .andExpect(jsonPath("$.priceVnd").value(42000))
                    .andExpect(jsonPath("$.viewsCount").value(0))
                    .andExpect(jsonPath("$.highlightPages", hasSize(2)));

            // Owner PATCH keeping existing objectKey (newKey1) + adding another with both isCover=true -> only 1 cover saved
            String newKey3 = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-hl2.webp";
            String keepExistingBody = objectMapper.writeValueAsString(Map.of(
                    "images", List.of(
                            Map.of("objectKey", newKey1, "label", "Ảnh bìa giữ lại", "isCover", true),
                            Map.of("objectKey", newKey3, "label", "Highlight thêm", "isCover", true)
                    )
            ));
            mockMvc.perform(patch("/api/v1/listings/{id}", listingId)
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(keepExistingBody))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.highlightPages", hasSize(2)));

            long coverCount = listingImageRepository.findAllByListingIdOrderBySortOrderAsc(listingId).stream()
                    .filter(img -> img.isCover())
                    .count();
            assertThat(coverCount).isEqualTo(1L);

            // Replaced images (key1 and newKey2) are cleaned up on MinIO, while kept newKey1 is preserved
            verify(minioStorageService).deleteObject(eq("unibook-public"), eq(key1));
            verify(minioStorageService).deleteObject(eq("unibook-public"), eq(newKey2));
            verify(minioStorageService, never()).deleteObject(eq("unibook-public"), eq(newKey1));

            // Other user cannot hijack owner's objectKey, and owner cannot reuse same objectKey in another listing
            mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(buildCreatePayload("SELL", "CO2003", "Chiếm dụng ảnh", 30000, "", 0, 85, newKey1)))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));

            mockMvc.perform(post("/api/v1/listings")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(buildCreatePayload("SELL", "CO2003", "Trùng ảnh tin khác", 30000, "", 0, 85, newKey1)))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));
        } finally {
            deleteListingCascade(listingId);
        }
    }

    private String buildCreatePayload(
            String mode,
            String courseCode,
            String title,
            int priceVnd,
            String swapTargetCourse,
            int swapDeltaVnd,
            int conditionPercent,
            String objectKey
    ) throws Exception {
        return objectMapper.writeValueAsString(Map.ofEntries(
                Map.entry("mode", mode),
                Map.entry("courseCode", courseCode),
                Map.entry("title", title),
                Map.entry("priceVnd", priceVnd),
                Map.entry("swapTargetCourse", swapTargetCourse),
                Map.entry("swapDeltaVnd", swapDeltaVnd),
                Map.entry("conditionPercent", conditionPercent),
                Map.entry("conditionNote", "Bìa phẳng, ít đánh dấu"),
                Map.entry("highlightTags", List.of("Chương 2 (Tr. 45–60)")),
                Map.entry("freebieDescription", "Tặng đề cương ôn tập"),
                Map.entry("campusSpotIds", List.of("cs1")),
                Map.entry("images", List.of(
                        Map.of("objectKey", objectKey, "label", "Ảnh bìa", "isCover", true)
                ))
        ));
    }

    private void deleteListingCascade(UUID listingId) {
        if (listingId == null) {
            return;
        }
        txTemplate.executeWithoutResult(status -> {
            listingImageRepository.deleteAllByListingId(listingId);
            listingRepository.deleteById(listingId);
        });
    }
}
