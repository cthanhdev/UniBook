package com.unibook.lab.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.repository.UserSessionRepository;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Instant;
import java.util.List;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.security.web.util.matcher.AntPathRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Validates `Authorization: Bearer ...` JWT headers and populates SecurityContext.
 * Returns `401 AUTH_401_EXPIRED` immediately on invalid/expired tokens except on OTP/reauth/refresh endpoints.
 */
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";
    private static final List<RequestMatcher> INVALID_TOKEN_BYPASS_MATCHERS = List.of(
            new AntPathRequestMatcher("/api/v1/auth/otp/**"),
            new AntPathRequestMatcher("/api/v1/auth/reauth"),
            new AntPathRequestMatcher("/api/v1/auth/refresh")
    );

    private final JwtService jwtService;
    private final UserSessionRepository userSessionRepository;
    private final ObjectMapper objectMapper;

    public JwtAuthenticationFilter(
            JwtService jwtService,
            UserSessionRepository userSessionRepository,
            ObjectMapper objectMapper
    ) {
        this.jwtService = jwtService;
        this.userSessionRepository = userSessionRepository;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        String authHeader = request.getHeader(HttpHeaders.AUTHORIZATION);
        if (authHeader == null || !authHeader.regionMatches(true, 0, BEARER_PREFIX, 0, BEARER_PREFIX.length())) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = authHeader.substring(BEARER_PREFIX.length()).trim();
        if (token.isEmpty()) {
            if (!shouldBypassInvalidToken(request)) {
                SecurityContextHolder.clearContext();
                SecurityConfig.writeErrorResponse(
                        response,
                        objectMapper,
                        HttpStatus.UNAUTHORIZED,
                        "AUTH_401_EXPIRED",
                        "Phiên đăng nhập không hợp lệ hoặc đã hết hạn."
                );
                return;
            }
            filterChain.doFilter(request, response);
            return;
        }

        try {
            AuthenticatedUser parsed = jwtService.parseAccessToken(token);
            Boolean liveVerified = userSessionRepository
                    .findVerifiedFlagIfActiveSession(parsed.sessionId(), parsed.userId(), Instant.now())
                    .orElse(null);
            if (liveVerified == null) {
                SecurityContextHolder.clearContext();
                if (!shouldBypassInvalidToken(request)) {
                    SecurityConfig.writeErrorResponse(
                            response,
                            objectMapper,
                            HttpStatus.UNAUTHORIZED,
                            "AUTH_401_EXPIRED",
                            "Phiên đăng nhập đã bị thu hồi hoặc hết hạn."
                    );
                    return;
                }
                filterChain.doFilter(request, response);
                return;
            }
            AuthenticatedUser principal = new AuthenticatedUser(
                    parsed.userId(),
                    parsed.sessionId(),
                    parsed.email(),
                    liveVerified
            );
            List<SimpleGrantedAuthority> authorities = liveVerified
                    ? List.of(new SimpleGrantedAuthority("ROLE_STUDENT"), new SimpleGrantedAuthority("ROLE_VERIFIED"))
                    : List.of(new SimpleGrantedAuthority("ROLE_STUDENT"));

            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(principal, null, authorities);
            authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));

            SecurityContext context = SecurityContextHolder.createEmptyContext();
            context.setAuthentication(authentication);
            SecurityContextHolder.setContext(context);
        } catch (JwtException ex) {
            SecurityContextHolder.clearContext();
            if (!shouldBypassInvalidToken(request)) {
                SecurityConfig.writeErrorResponse(
                        response,
                        objectMapper,
                        HttpStatus.UNAUTHORIZED,
                        "AUTH_401_EXPIRED",
                        "Phiên đăng nhập không hợp lệ hoặc đã hết hạn."
                );
                return;
            }
        }

        filterChain.doFilter(request, response);
    }

    private boolean shouldBypassInvalidToken(HttpServletRequest request) {
        return INVALID_TOKEN_BYPASS_MATCHERS.stream().anyMatch(matcher -> matcher.matches(request));
    }
}
