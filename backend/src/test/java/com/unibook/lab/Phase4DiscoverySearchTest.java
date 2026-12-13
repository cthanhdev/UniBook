package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseAlertRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.service.AuthService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase4DiscoverySearchTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private ListingRepository listingRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private CampusRepository campusRepository;

    @Autowired
    private CourseAlertRepository courseAlertRepository;

    @Autowired
    private AuthService authService;

    @Test
    void feedFiltersByCampusExcludesSoldAndHiddenAndHandlesNewCampusEmpty() throws Exception {
        User seller = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();
        Listing hiddenListing = listingRepository.save(new Listing(
                seller, cs1, "CO2003", "Sách đang tạm ẩn test", "Hidden", "NXB", "CSE", "blue",
                ListingMode.SELL, 40000, null, null, 0, 90, "Ẩn tạm thời",
                "Chưa viết", "[]", null, "[]", ListingStatus.ACTIVE
        ));
        hiddenListing.setHidden(true);
        hiddenListing = listingRepository.save(hiddenListing);

        try {
            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "all"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.isNewCampusEmpty").value(false))
                    .andExpect(jsonPath("$.totalCampusBooks").value(8))
                    .andExpect(jsonPath("$.totalElements").value(8))
                    .andExpect(jsonPath("$.totalPages").value(1))
                    .andExpect(jsonPath("$.hasNext").value(false))
                    .andExpect(jsonPath("$.items", hasSize(8)))
                    .andExpect(jsonPath("$.items[*].title", everyItem(not("Sách đang tạm ẩn test"))))
                    .andExpect(jsonPath("$.items[*].title", everyItem(not("Giáo trình Cấu trúc dữ liệu (Bản in lần 1 — Đã bán)"))));

            mockMvc.perform(get("/api/v1/listings/feed")
                            .param("campusId", "all")
                            .param("page", "0")
                            .param("size", "3"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.page").value(0))
                    .andExpect(jsonPath("$.size").value(3))
                    .andExpect(jsonPath("$.totalElements").value(8))
                    .andExpect(jsonPath("$.totalPages").value(3))
                    .andExpect(jsonPath("$.hasNext").value(true))
                    .andExpect(jsonPath("$.items", hasSize(3)));

            mockMvc.perform(get("/api/v1/listings/feed")
                            .param("campusId", "all")
                            .param("page", "2")
                            .param("size", "3"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.page").value(2))
                    .andExpect(jsonPath("$.hasNext").value(false))
                    .andExpect(jsonPath("$.items", hasSize(2)));

            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "cs1"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items[*].campusId", everyItem(is("cs1"))));

            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "cs2"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items[*].campusId", everyItem(is("cs2"))));

            mockMvc.perform(get("/api/v1/listings/feed").param("campusId", "new_campus"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.isNewCampusEmpty").value(true))
                    .andExpect(jsonPath("$.totalCampusBooks").value(0))
                    .andExpect(jsonPath("$.items", hasSize(0)));

            mockMvc.perform(get("/api/v1/listings/feed").param("quickChip", "freebie"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items", hasSize(1)))
                    .andExpect(jsonPath("$.items[0].mode").value("FREEBIE"));

            mockMvc.perform(get("/api/v1/listings/feed").param("quickChip", "minCondition85"))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.items[*].conditionPercent", everyItem(greaterThanOrEqualTo(85))));
        } finally {
            listingRepository.deleteById(hiddenListing.getId());
        }
    }

    @Test
    void searchCountMatchesSearchResultsExactlyAcrossFilterCombinations() throws Exception {
        assertCountMatchesResults(null, "ALL", false, false, false, "all", null);
        assertCountMatchesResults(null, "SELL", true, true, false, "cs1", null);
        assertCountMatchesResults(null, "ALL", false, false, true, "all", null);
        assertCountMatchesResults("Giải thuật", "ALL", false, false, false, "all", null);
        assertCountMatchesResults(null, "SWAP", false, false, false, "all", null);
        assertCountMatchesResults(null, "ALL", false, false, false, "all", "CO2003");

        mockMvc.perform(get("/api/v1/listings/search/count").param("mode", "INVALID_MODE"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.mode").isNotEmpty());
    }

    @Test
    void nextSemesterAutoMatchCourseAlertsAndCatalogCountsWorkEndToEnd() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String jwt = authService.createSessionForUser(minhAnh, "Phase4 Test").accessToken();

        // Catalog count reflects 2 active CO2003 listings (excluding SOLD)
        mockMvc.perform(get("/api/v1/universities/hcmut/courses"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.code=='CO2003')].matchedListingsCount").value(2));

        // Explicit courseCodes query
        mockMvc.perform(get("/api/v1/recommendations/next-semester")
                        .param("courseCodes", "CO2003,MT2013"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(2)))
                .andExpect(jsonPath("$[0].courseCode").value("CO2003"))
                .andExpect(jsonPath("$[0].listings", hasSize(2)))
                .andExpect(jsonPath("$[1].courseCode").value("MT2013"))
                .andExpect(jsonPath("$[1].listings", hasSize(1)));

        // Authenticated without courseCodes reads user_next_semester_courses (CO2003, MT2013, MT1005)
        mockMvc.perform(get("/api/v1/recommendations/next-semester")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)));

        // Course alerts require auth and are idempotent
        mockMvc.perform(post("/api/v1/alerts/courses/MT3011"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(post("/api/v1/alerts/courses/mt3011")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.courseCode").value("MT3011"))
                .andExpect(jsonPath("$.subscribed").value(true));

        mockMvc.perform(post("/api/v1/alerts/courses/MT3011")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.subscribed").value(true));
        assertThat(courseAlertRepository.existsByUserIdAndCourseCode(minhAnh.getId(), "MT3011")).isTrue();

        mockMvc.perform(delete("/api/v1/alerts/courses/MT3011")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.subscribed").value(false));

        mockMvc.perform(delete("/api/v1/alerts/courses/MT3011")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + jwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.subscribed").value(false));
        assertThat(courseAlertRepository.existsByUserIdAndCourseCode(minhAnh.getId(), "MT3011")).isFalse();
    }

    private void assertCountMatchesResults(
            String q,
            String mode,
            boolean minCondition85,
            boolean hasFreebie,
            boolean lowHighlight,
            String campusId,
            String courseCode
    ) throws Exception {
        var countReq = get("/api/v1/listings/search/count")
                .param("mode", mode)
                .param("minCondition85", String.valueOf(minCondition85))
                .param("hasFreebie", String.valueOf(hasFreebie))
                .param("lowHighlight", String.valueOf(lowHighlight))
                .param("campusId", campusId);
        var searchReq = get("/api/v1/listings/search")
                .param("mode", mode)
                .param("minCondition85", String.valueOf(minCondition85))
                .param("hasFreebie", String.valueOf(hasFreebie))
                .param("lowHighlight", String.valueOf(lowHighlight))
                .param("campusId", campusId);
        if (q != null) {
            countReq = countReq.param("q", q);
            searchReq = searchReq.param("q", q);
        }
        if (courseCode != null) {
            countReq = countReq.param("courseCode", courseCode);
            searchReq = searchReq.param("courseCode", courseCode);
        }

        MvcResult countRes = mockMvc.perform(countReq).andExpect(status().isOk()).andReturn();
        long count = objectMapper.readTree(countRes.getResponse().getContentAsString()).get("count").asLong();

        MvcResult searchRes = mockMvc.perform(searchReq).andExpect(status().isOk()).andReturn();
        JsonNode items = objectMapper.readTree(searchRes.getResponse().getContentAsString()).get("items");

        assertThat(items.size()).isEqualTo(count);
    }
}
