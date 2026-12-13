package com.unibook.lab;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = {
        "unibook.lab.dev-admin-key=secret-dev-key",
        "unibook.lab.expose-dev-otp=false",
        "unibook.auth.id-card-presign-max-per-minute=2"
})
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase3SecurityGuardTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void devEndpointsRequireAdminKeyOtpHiddenWhenDisabledAndPresignRateLimited() throws Exception {
        mockMvc.perform(get("/api/v1/dev/verification/id-card/pending"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("AUTH_403_UNVERIFIED"));

        mockMvc.perform(get("/api/v1/dev/verification/id-card/pending")
                        .header("X-Dev-Admin-Key", "secret-dev-key"))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "mode", "REGISTER",
                                "universityId", "hcmut",
                                "email", "2499777@hcmut.edu.vn",
                                "mssv", "2499777"
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.devOtpCode").doesNotExist());

        String presignBody = """
                {"fileName":"card.webp","contentType":"image/webp"}
                """;
        mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(presignBody))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(presignBody))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/v1/verification/id-card/presign")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(presignBody))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("RATE_LIMIT_LOCKED"));
    }
}
