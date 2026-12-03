package com.unibook.lab.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Configures Swagger UI and Bearer JWT Authorize button for LAB testing.
 */
@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI unibookLabOpenApi() {
        final String schemeName = "bearerAuth";
        return new OpenAPI()
                .info(new Info()
                        .title("UniBook Campus Exchange — LAB Backend API")
                        .version("0.1.0-lab")
                        .description("Simplified Spring Boot LAB API aligned with docs/backend/LAB-BACKEND-SPEC.md"))
                .components(new Components().addSecuritySchemes(
                        schemeName,
                        new SecurityScheme()
                                .name(schemeName)
                                .type(SecurityScheme.Type.HTTP)
                                .scheme("bearer")
                                .bearerFormat("JWT")));
    }
}
