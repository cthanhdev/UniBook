package com.unibook.lab.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.exception.ApiErrorResponse;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

/**
 * Configures stateless JWT authentication and JSON error envelopes for 401/403 responses.
 */
@Configuration
@EnableMethodSecurity
public class SecurityConfig {

    @Bean
    public SecurityFilterChain securityFilterChain(
            HttpSecurity http,
            JwtAuthenticationFilter jwtAuthenticationFilter,
            ObjectMapper objectMapper
    ) throws Exception {
        http
                .csrf(AbstractHttpConfigurer::disable)
                .cors(Customizer.withDefaults())
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .exceptionHandling(exceptions -> exceptions
                        .authenticationEntryPoint(unauthorizedEntryPoint(objectMapper))
                        .accessDeniedHandler(forbiddenAccessHandler(objectMapper))
                )
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                        .requestMatchers(HttpMethod.POST,
                                "/api/v1/verification/id-card/presign",
                                "/api/v1/verification/id-card"
                        ).permitAll()
                        .requestMatchers(HttpMethod.GET,
                                "/api/v1/me/capabilities",
                                "/api/v1/courses/*/price-guide",
                                "/api/v1/listings/feed",
                                "/api/v1/listings/search",
                                "/api/v1/listings/search/count",
                                "/api/v1/listings/alternatives",
                                "/api/v1/listings/*",
                                "/api/v1/recommendations/next-semester",
                                "/api/v1/users/*/public-profile",
                                "/api/v1/users/*/reviews"
                        ).permitAll()
                        .requestMatchers("/api/v1/dev/**").permitAll()
                        .requestMatchers(
                                "/api/v1/health",
                                "/api/v1/universities/**",
                                "/api/v1/campuses",
                                "/api/v1/auth/otp/**",
                                "/api/v1/auth/reauth",
                                "/api/v1/auth/refresh",
                                "/api/v1/auth/me",
                                "/swagger-ui.html",
                                "/swagger-ui/**",
                                "/v3/api-docs/**"
                        ).permitAll()
                        .requestMatchers(
                                "/api/v1/students/me/preferences",
                                "/api/v1/auth/sessions/**"
                        ).authenticated()
                        .anyRequest().authenticated()
                )
                .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    @Bean
    public FilterRegistrationBean<JwtAuthenticationFilter> jwtFilterRegistration(
            JwtAuthenticationFilter jwtAuthenticationFilter
    ) {
        FilterRegistrationBean<JwtAuthenticationFilter> registration =
                new FilterRegistrationBean<>(jwtAuthenticationFilter);
        registration.setEnabled(false);
        return registration;
    }

    private AuthenticationEntryPoint unauthorizedEntryPoint(ObjectMapper objectMapper) {
        return (request, response, authException) -> writeErrorResponse(
                response,
                objectMapper,
                HttpStatus.UNAUTHORIZED,
                "AUTH_401_EXPIRED",
                "Phiên đăng nhập đã hết hạn hoặc chưa xác thực."
        );
    }

    private AccessDeniedHandler forbiddenAccessHandler(ObjectMapper objectMapper) {
        return (request, response, accessDeniedException) -> writeErrorResponse(
                response,
                objectMapper,
                HttpStatus.FORBIDDEN,
                "AUTH_403_UNVERIFIED",
                "Tài khoản sinh viên chưa được xác minh để thực hiện thao tác này."
        );
    }

    static void writeErrorResponse(
            HttpServletResponse response,
            ObjectMapper objectMapper,
            HttpStatus status,
            String code,
            String message
    ) throws IOException {
        response.setStatus(status.value());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        ApiErrorResponse payload = ApiErrorResponse.of(
                code,
                message,
                status.value(),
                null,
                null,
                null
        );
        objectMapper.writeValue(response.getWriter(), payload);
    }
}
