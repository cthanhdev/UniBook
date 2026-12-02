package com.unibook;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.unibook.common.error.ApiErrorCode;
import com.unibook.common.error.ApiException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

@SpringBootTest
@AutoConfigureMockMvc
@Testcontainers
@ActiveProfiles("test")
@Import(UniBookApplicationTests.TestErrorController.class)
class UniBookApplicationTests {

    @Container
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @DynamicPropertySource
    static void configureDatasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", postgres::getJdbcUrl);
        registry.add("spring.datasource.username", postgres::getUsername);
        registry.add("spring.datasource.password", postgres::getPassword);
    }

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Test
    void flywayV1ProvisionsExtensionsAndShedlock() {
        Integer extCount = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM pg_extension WHERE extname IN ('pgcrypto', 'pg_trgm', 'unaccent')",
                Integer.class);
        assertThat(extCount).isEqualTo(3);

        Integer shedlockExists = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = 'shedlock'",
                Integer.class);
        assertThat(shedlockExists).isEqualTo(1);
    }

    @Test
    void pingAndReadinessExposeInstanceMetadata() throws Exception {
        mockMvc.perform(get("/api/v1/system/ping").header("X-Request-Id", "req-p0-001"))
                .andExpect(status().isOk())
                .andExpect(header().string("X-Request-Id", "req-p0-001"))
                .andExpect(header().string("X-Upstream-Instance", "spring-api-test"))
                .andExpect(jsonPath("$.service").value("unibook-api"))
                .andExpect(jsonPath("$.instanceId").value("spring-api-test"))
                .andExpect(jsonPath("$.status").value("UP"));

        mockMvc.perform(get("/api/v1/system/db-check"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.database").value("postgresql"))
                .andExpect(jsonPath("$.healthCheckRows").value(1));

        mockMvc.perform(get("/actuator/health/readiness"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));
    }

    @Test
    void globalExceptionHandlerMatchesUnifiedErrorContract() throws Exception {
        mockMvc.perform(post("/test-errors/validate")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.email").exists())
                .andExpect(jsonPath("$.requestId").isNotEmpty());

        mockMvc.perform(get("/test-errors/unverified"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("UNVERIFIED_STUDENT"));
    }

    @TestConfiguration
    static class TestErrorController {

        @RestController
        static class DummyController {
            record SamplePayload(@NotBlank(message = "Email bắt buộc") String email) {}

            @PostMapping("/test-errors/validate")
            void validate(@Valid @RequestBody SamplePayload payload) {}

            @GetMapping("/test-errors/unverified")
            void unverified() {
                throw new ApiException(
                        ApiErrorCode.UNVERIFIED_STUDENT,
                        "Tài khoản cần xác minh sinh viên trước khi thao tác.");
            }
        }
    }
}
