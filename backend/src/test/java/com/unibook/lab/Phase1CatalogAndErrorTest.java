package com.unibook.lab;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.UniversityRepository;
import com.unibook.lab.seed.DataSeeder;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase1CatalogAndErrorTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private DataSeeder dataSeeder;

    @Autowired
    private UniversityRepository universityRepository;

    @Autowired
    private CampusRepository campusRepository;

    @Autowired
    private CourseRepository courseRepository;

    @Test
    void dataSeederIsIdempotentAndMatchesExpectedCounts() {
        dataSeeder.run(new DefaultApplicationArguments());

        assertThat(universityRepository.count()).isEqualTo(4);
        assertThat(campusRepository.count()).isEqualTo(7);
        assertThat(courseRepository.count()).isEqualTo(16);
    }

    @Test
    void healthEndpointReturnsUp() throws Exception {
        mockMvc.perform(get("/api/v1/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"))
                .andExpect(jsonPath("$.profile").value("test"))
                .andExpect(jsonPath("$.storageReady").isBoolean());
    }

    @Test
    void catalogEndpointsReturnSeededDataAndStandard404Envelope() throws Exception {
        mockMvc.perform(get("/api/v1/universities"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(4)))
                .andExpect(jsonPath("$[0].id").value("hcmus"))
                .andExpect(jsonPath("$[1].id").value("hcmut"));

        mockMvc.perform(get("/api/v1/campuses").param("universityId", "hcmut"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(4)))
                .andExpect(jsonPath("$[0].id").value("all"))
                .andExpect(jsonPath("$[1].id").value("cs1"))
                .andExpect(jsonPath("$[2].id").value("cs2"))
                .andExpect(jsonPath("$[3].id").value("new_campus"))
                .andExpect(jsonPath("$[3].isNewLaunchEmpty").value(true));

        mockMvc.perform(get("/api/v1/campuses").param("universityId", "hcmus"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)))
                .andExpect(jsonPath("$[1].id").value("hcmus_cs1"));

        mockMvc.perform(get("/api/v1/universities/hcmut/courses"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(7)));

        mockMvc.perform(get("/api/v1/universities/uit/courses"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)));

        mockMvc.perform(get("/api/v1/universities/unknown-id/courses"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_404_NOT_FOUND"))
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.resourceId").value("unknown-id"))
                .andExpect(jsonPath("$.timestamp").isNotEmpty());
    }
}
