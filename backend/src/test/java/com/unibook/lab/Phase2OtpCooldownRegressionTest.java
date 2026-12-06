package com.unibook.lab;

import static org.hamcrest.Matchers.greaterThan;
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

@SpringBootTest(properties = "unibook.auth.otp-resend-cooldown-seconds=119")
@AutoConfigureMockMvc
@ActiveProfiles("test")
class Phase2OtpCooldownRegressionTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void immediateOtpResendWithinCooldownReturns429WithRetryAfter() throws Exception {
        String body = objectMapper.writeValueAsString(Map.of(
                "mode", "REGISTER",
                "universityId", "hcmut",
                "email", "2499899@hcmut.edu.vn",
                "mssv", "2499899"
        ));

        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.resendCooldownSeconds").value(119));

        mockMvc.perform(post("/api/v1/auth/otp/request")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("RATE_LIMIT_LOCKED"))
                .andExpect(jsonPath("$.retryAfterSeconds").value(greaterThan(0)));
    }
}
