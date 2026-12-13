package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.service.AuthService;
import com.unibook.lab.service.ListingManageService;
import com.unibook.lab.service.MinioStorageService;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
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

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase7StorefrontProfileTest {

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
    private ListingManageService listingManageService;

    @MockitoSpyBean
    private MinioStorageService minioStorageService;

    @Test
    void storefrontTabsAndFullLifecycleStateTransitionsAndMinioCleanup() throws Exception {
        doNothing().when(minioStorageService).deleteObject(anyString(), anyString());

        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String ownerToken = authService.createSessionForUser(quocHuy, "Phase7 Owner").accessToken();
        String otherToken = authService.createSessionForUser(minhAnh, "Phase7 Other").accessToken();

        String objectKey = "listings/" + quocHuy.getId() + "/2026-12/" + UUID.randomUUID() + "-p7.webp";
        String createPayload = objectMapper.writeValueAsString(Map.ofEntries(
                Map.entry("mode", "SELL"),
                Map.entry("courseCode", "EE3001"),
                Map.entry("title", "Mạch Điện Tử — Phase 7 Lifecycle Test"),
                Map.entry("priceVnd", 52000),
                Map.entry("swapTargetCourse", ""),
                Map.entry("swapDeltaVnd", 0),
                Map.entry("conditionPercent", 91),
                Map.entry("conditionNote", "Sách đẹp, trang sạch"),
                Map.entry("highlightTags", List.of("Chương 3 BJT")),
                Map.entry("freebieDescription", "Tặng đề cương"),
                Map.entry("campusSpotIds", List.of("cs1")),
                Map.entry("images", List.of(Map.of("objectKey", objectKey, "label", "Ảnh bìa", "isCover", true)))
        ));

        MvcResult created = mockMvc.perform(post("/api/v1/listings")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(createPayload))
                .andExpect(status().isCreated())
                .andReturn();
        UUID listingId = UUID.fromString(
                objectMapper.readTree(created.getResponse().getContentAsString()).get("listingId").asText()
        );

        // Appears in owner storefront ACTIVE tab
        mockMvc.perform(get("/api/v1/me/listings")
                        .param("status", "ACTIVE")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", hasItem(listingId.toString())));

        // Non-owner cannot change state -> 403 AUTH_403_UNVERIFIED
        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"hidden\":true}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("AUTH_403_UNVERIFIED"));

        // 1. ACTIVE -> HIDDEN
        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"hidden\":true}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("ACTIVE"))
                .andExpect(jsonPath("$.isHidden").value(true));

        mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "all"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[*].id", not(hasItem(listingId.toString()))));

        // 2. HIDDEN -> VISIBLE
        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"hidden\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isHidden").value(false));

        // 3. ACTIVE -> SOLD (blocks edit & hidden toggle, TRASH restore keeps SOLD) -> 1-tap relist SOLD -> ACTIVE
        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"sold\":true}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("SOLD"))
                .andExpect(jsonPath("$.completedRatingLabel").value("Xem đánh giá 4.9 ★"));

        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"hidden\":true}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        mockMvc.perform(patch("/api/v1/listings/{id}", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Sửa tin đã bán\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        // SOLD -> TRASH -> RESTORE must stay SOLD (not turn into ACTIVE)
        mockMvc.perform(delete("/api/v1/listings/{id}", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("TRASH"));

        mockMvc.perform(post("/api/v1/listings/{id}/restore", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("SOLD"));

        mockMvc.perform(patch("/api/v1/listings/{id}/state", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"sold\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("ACTIVE"));

        // Restore or permanent delete while ACTIVE -> 422 VALIDATION_ERROR
        mockMvc.perform(post("/api/v1/listings/{id}/restore", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));

        mockMvc.perform(delete("/api/v1/listings/{id}/permanent", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"confirmCourseCode\":\"EE3001\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));

        // 4. ACTIVE -> TRASH (30d) -> RESTORE -> TRASH
        mockMvc.perform(delete("/api/v1/listings/{id}", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("TRASH"))
                .andExpect(jsonPath("$.daysRemainingInTrash").value(30));

        mockMvc.perform(get("/api/v1/me/listings")
                        .param("status", "TRASH")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", hasItem(listingId.toString())));

        mockMvc.perform(post("/api/v1/listings/{id}/restore", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("ACTIVE"));

        mockMvc.perform(delete("/api/v1/listings/{id}", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tab").value("TRASH"));

        // Expired TRASH listing (>30 days) cannot be restored -> 409 CONFLICT_409
        Listing trashed = listingRepository.findById(listingId).orElseThrow();
        trashed.setTrashExpiresAt(Instant.now().minus(1, ChronoUnit.DAYS));
        listingRepository.saveAndFlush(trashed);

        mockMvc.perform(post("/api/v1/listings/{id}/restore", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        // Restore valid expiration before testing permanent delete
        trashed.setTrashExpiresAt(Instant.now().plus(29, ChronoUnit.DAYS));
        listingRepository.saveAndFlush(trashed);

        // 5. Wrong confirmCourseCode -> 422 VALIDATION_ERROR
        mockMvc.perform(delete("/api/v1/listings/{id}/permanent", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"confirmCourseCode\":\"WRONG\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.confirmCourseCode").isNotEmpty());

        // 6. Matching confirmCourseCode (case-insensitive) -> 204 No Content & MinIO object cleanup
        mockMvc.perform(delete("/api/v1/listings/{id}/permanent", listingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"confirmCourseCode\":\"ee3001\"}"))
                .andExpect(status().isNoContent());

        assertThat(listingRepository.findById(listingId)).isEmpty();
        verify(minioStorageService).deleteObject(eq("unibook-public"), eq(objectKey));

        assertThat(listingManageService.purgeExpiredTrashListings()).isZero();
    }

    @Test
    void activeDealBlocksSoftDeleteWith409Conflict() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String token = authService.createSessionForUser(minhAnh, "Phase7 Conflict").accessToken();

        Listing mt1005 = listingRepository.findAllBySellerIdAndStatusOrderByCreatedAtDesc(
                        minhAnh.getId(), ListingStatus.ACTIVE).stream()
                .filter(l -> "MT1005".equals(l.getCourseCode()) && l.isHasActiveDeal())
                .findFirst()
                .orElseThrow();

        mockMvc.perform(patch("/api/v1/listings/{id}/state", mt1005.getId())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"sold\":false}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        mockMvc.perform(patch("/api/v1/listings/{id}", mt1005.getId())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"priceVnd\":12000}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        mockMvc.perform(delete("/api/v1/listings/{id}", mt1005.getId())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CONFLICT_409"));

        Listing reloaded = listingRepository.findById(mt1005.getId()).orElseThrow();
        assertThat(reloaded.getStatus()).isEqualTo(ListingStatus.ACTIVE);
    }

    @Test
    void profileSummaryPublicSellerProfileAndReviewBreakdownsMatchDb() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        String token = authService.createSessionForUser(minhAnh, "Phase7 Profile").accessToken();

        mockMvc.perform(get("/api/v1/me/profile"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(get("/api/v1/me/profile")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value(minhAnh.getId().toString()))
                .andExpect(jsonPath("$.displayName").value("Nguyễn Minh Anh"))
                .andExpect(jsonPath("$.isVerified").value(true))
                .andExpect(jsonPath("$.activeCount").value(4))
                .andExpect(jsonPath("$.soldCount").value(0))
                .andExpect(jsonPath("$.favoriteCount").value(2))
                .andExpect(jsonPath("$.reviewCount").value(3))
                .andExpect(jsonPath("$.featuredListingTitle").isNotEmpty());

        mockMvc.perform(get("/api/v1/users/{id}/public-profile", quocHuy.getId()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sellerId").value(quocHuy.getId().toString()))
                .andExpect(jsonPath("$.displayName").value("Trần Quốc Huy"))
                .andExpect(jsonPath("$.ratingAvg").value(4.8))
                .andExpect(jsonPath("$.reviewCount").value(5))
                .andExpect(jsonPath("$.completedDealsCount").value(22))
                .andExpect(jsonPath("$.activeListings", hasSize(4)))
                .andExpect(jsonPath("$.recentReviews", hasSize(5)));

        mockMvc.perform(get("/api/v1/users/{id}/reviews", quocHuy.getId()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sellerId").value(quocHuy.getId().toString()))
                .andExpect(jsonPath("$.ratingAvg").value(4.8))
                .andExpect(jsonPath("$.totalCount").value(5))
                .andExpect(jsonPath("$.fiveStarCount").value(4))
                .andExpect(jsonPath("$.fourStarCount").value(1))
                .andExpect(jsonPath("$.sellerRoleCount").value(3))
                .andExpect(jsonPath("$.buyerRoleCount").value(2))
                .andExpect(jsonPath("$.swapCount").value(2))
                .andExpect(jsonPath("$.items", hasSize(5)));

        UUID missingUserId = UUID.randomUUID();
        mockMvc.perform(get("/api/v1/users/{id}/public-profile", missingUserId))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                .andExpect(jsonPath("$.resourceId").value(missingUserId.toString()));

        mockMvc.perform(get("/api/v1/users/{id}/reviews", missingUserId))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"));
    }
}
