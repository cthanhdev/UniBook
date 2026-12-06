package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Favorite;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.security.JwtService;
import com.unibook.lab.service.FavoriteService;
import java.util.List;
import java.util.UUID;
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
class Phase5BookDetailFavoriteTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private ListingRepository listingRepository;

    @Autowired
    private FavoriteRepository favoriteRepository;

    @Autowired
    private FavoriteService favoriteService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private CampusRepository campusRepository;

    @Autowired
    private JwtService jwtService;

    @Test
    void bookDetailReturnsHighlightsIncrementsViewsAndHandlesSoldAndTrash() throws Exception {
        Listing co2003Main = findActiveListing("CO2003", "Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG");
        Listing soldListing = listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.SOLD && "CO2003".equals(l.getCourseCode()))
                .findFirst()
                .orElseThrow();

        int initialViews = co2003Main.getViewsCount();

        mockMvc.perform(get("/api/v1/listings/{listingId}", co2003Main.getId()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(co2003Main.getId().toString()))
                .andExpect(jsonPath("$.courseCode").value("CO2003"))
                .andExpect(jsonPath("$.status").value("AVAILABLE"))
                .andExpect(jsonPath("$.highlightPages", hasSize(4)))
                .andExpect(jsonPath("$.seller.isVerified").value(true))
                .andExpect(jsonPath("$.seller.handoffSpots", hasSize(3)))
                .andExpect(jsonPath("$.viewsCount").value(initialViews + 1));

        mockMvc.perform(get("/api/v1/listings/{listingId}", co2003Main.getId()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.viewsCount").value(initialViews + 2));

        mockMvc.perform(get("/api/v1/listings/{listingId}", soldListing.getId()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(soldListing.getId().toString()))
                .andExpect(jsonPath("$.status").value("SOLD"));

        UUID missingId = UUID.randomUUID();
        mockMvc.perform(get("/api/v1/listings/{listingId}", missingId))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                .andExpect(jsonPath("$.resourceId").value(missingId.toString()));

        User seller = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();
        Listing trashListing = listingRepository.save(new Listing(
                seller, cs1, "CO2003", "Sách đã xóa tạm thời", "Trash", "NXB", "CSE", "neutral",
                ListingMode.SELL, 30000, null, null, 0, 80, "Đã xóa",
                "Chưa viết", "[]", null, "[]", ListingStatus.TRASH
        ));

        try {
            mockMvc.perform(get("/api/v1/listings/{listingId}", trashListing.getId()))
                    .andExpect(status().isNotFound())
                    .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                    .andExpect(jsonPath("$.resourceId").value(trashListing.getId().toString()));
        } finally {
            listingRepository.deleteById(trashListing.getId());
        }
    }

    @Test
    void alternativesReturnOnlyActiveSameCourseExcludingRequestedAndSold() throws Exception {
        Listing co2003Main = findActiveListing("CO2003", "Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG");
        Listing co2003Alt = findActiveListing("CO2003", "Cấu trúc dữ liệu & Giải thuật (Bản bài tập thực hành)");
        Listing soldListing = listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.SOLD && "CO2003".equals(l.getCourseCode()))
                .findFirst()
                .orElseThrow();

        mockMvc.perform(get("/api/v1/listings/alternatives")
                        .param("courseCode", "co2003")
                        .param("excludeListingId", co2003Main.getId().toString()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].id").value(co2003Alt.getId().toString()))
                .andExpect(jsonPath("$[0].courseCode").value("CO2003"))
                .andExpect(jsonPath("$[*].id", everyItem(not(co2003Main.getId().toString()))))
                .andExpect(jsonPath("$[*].id", everyItem(not(soldListing.getId().toString()))));
    }

    @Test
    void favoriteToggleIsIdempotentEnforcesAuthAndReturns404ForMissingOrTrash() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        String token = jwtService.issueAccessToken(minhAnh.getId(), UUID.randomUUID(), minhAnh.getEmail(), true);
        Listing mt2013 = findActiveListing("MT2013", "Giáo trình Xác suất Thống kê (Kèm bộ đề thi)");

        mockMvc.perform(put("/api/v1/favorites/{listingId}", mt2013.getId()))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        mockMvc.perform(get("/api/v1/me/favorites"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("AUTH_401_EXPIRED"));

        UUID missingId = UUID.randomUUID();
        mockMvc.perform(put("/api/v1/favorites/{listingId}", missingId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                .andExpect(jsonPath("$.resourceId").value(missingId.toString()));

        try {
            mockMvc.perform(put("/api/v1/favorites/{listingId}", mt2013.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.listingId").value(mt2013.getId().toString()))
                    .andExpect(jsonPath("$.isFavorite").value(true))
                    .andExpect(jsonPath("$.favoriteCount").value(1));

            // Second PUT must remain idempotent and not double-increment favoriteCount
            mockMvc.perform(put("/api/v1/favorites/{listingId}", mt2013.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.isFavorite").value(true))
                    .andExpect(jsonPath("$.favoriteCount").value(1));

            mockMvc.perform(delete("/api/v1/favorites/{listingId}", mt2013.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.isFavorite").value(false))
                    .andExpect(jsonPath("$.favoriteCount").value(0));

            // Second DELETE remains idempotent
            mockMvc.perform(delete("/api/v1/favorites/{listingId}", mt2013.getId())
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.isFavorite").value(false))
                    .andExpect(jsonPath("$.favoriteCount").value(0));
        } finally {
            favoriteService.removeFavorite(minhAnh.getId(), mt2013.getId());
        }
    }

    @Test
    void meFavoritesMapsAvailableSoldRemoved404AndFeedHydratesIsFavorite() throws Exception {
        User minhAnh = userRepository.findByEmailIgnoreCase("minhanh@hcmut.edu.vn").orElseThrow();
        User quocHuy = userRepository.findByEmailIgnoreCase("quochuy@hcmut.edu.vn").orElseThrow();
        Campus cs1 = campusRepository.findById("cs1").orElseThrow();
        String token = jwtService.issueAccessToken(minhAnh.getId(), UUID.randomUUID(), minhAnh.getEmail(), true);

        Listing co2003Main = findActiveListing("CO2003", "Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG");
        Listing soldListing = listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.SOLD && "CO2003".equals(l.getCourseCode()))
                .findFirst()
                .orElseThrow();
        Listing trashListing = listingRepository.save(new Listing(
                quocHuy, cs1, "CO2007", "Sách đã xóa khỏi hệ thống", "Trash Fav", "NXB", "CSE", "neutral",
                ListingMode.SELL, 30000, null, null, 0, 80, "Đã gỡ",
                "Chưa viết", "[]", null, "[]", ListingStatus.TRASH
        ));

        favoriteRepository.save(new Favorite(minhAnh, soldListing));
        favoriteRepository.save(new Favorite(minhAnh, trashListing));

        try {
            MvcResult favResult = mockMvc.perform(get("/api/v1/me/favorites")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$[*].id", hasItem(co2003Main.getId().toString())))
                    .andReturn();

            JsonNode favArray = objectMapper.readTree(favResult.getResponse().getContentAsString());
            assertThat(favArray.isArray()).isTrue();

            String soldMappedStatus = null;
            String trashMappedStatus = null;
            for (JsonNode item : favArray) {
                String id = item.path("id").asText();
                if (soldListing.getId().toString().equals(id)) {
                    soldMappedStatus = item.path("status").asText();
                } else if (trashListing.getId().toString().equals(id)) {
                    trashMappedStatus = item.path("status").asText();
                }
            }
            assertThat(soldMappedStatus).isEqualTo("SOLD");
            assertThat(trashMappedStatus).isEqualTo("REMOVED_404");

            MvcResult feedResult = mockMvc.perform(get("/api/v1/listings/feed")
                            .param("campusId", "all")
                            .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                    .andExpect(status().isOk())
                    .andReturn();

            JsonNode feedItems = objectMapper.readTree(feedResult.getResponse().getContentAsString()).path("items");
            Boolean co2003MainFav = null;
            Boolean mt2013Fav = null;
            for (JsonNode item : feedItems) {
                String course = item.path("courseCode").asText();
                if (co2003Main.getId().toString().equals(item.path("id").asText())) {
                    co2003MainFav = item.path("isFavorite").asBoolean();
                } else if ("MT2013".equals(course)) {
                    mt2013Fav = item.path("isFavorite").asBoolean();
                }
            }
            assertThat(co2003MainFav).isTrue();
            assertThat(mt2013Fav).isFalse();
        } finally {
            favoriteRepository.deleteAll(favoriteRepository.findAllByUserIdOrderByCreatedAtDesc(minhAnh.getId()).stream()
                    .filter(f -> List.of(soldListing.getId(), trashListing.getId()).contains(f.getListing().getId()))
                    .toList());
            listingRepository.deleteById(trashListing.getId());
        }
    }

    private Listing findActiveListing(String courseCode, String title) {
        return listingRepository.findAll().stream()
                .filter(l -> l.getStatus() == ListingStatus.ACTIVE
                        && courseCode.equals(l.getCourseCode())
                        && title.equals(l.getTitle()))
                .findFirst()
                .orElseThrow();
    }
}
