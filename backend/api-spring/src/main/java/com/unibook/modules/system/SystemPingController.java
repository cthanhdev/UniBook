package com.unibook.modules.system;

import jakarta.servlet.http.HttpServletResponse;
import java.time.Instant;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Lightweight system endpoints used by Pingora LB verification and smoke checks in Phase 0.
 */
@RestController
@RequestMapping("/api/v1/system")
public class SystemPingController {

    private final JdbcTemplate jdbcTemplate;
    private final String instanceId;

    public SystemPingController(
            JdbcTemplate jdbcTemplate,
            @Value("${unibook.instance-id:spring-api-local}") String instanceId) {
        this.jdbcTemplate = jdbcTemplate;
        this.instanceId = instanceId;
    }

    @GetMapping("/ping")
    public Map<String, Object> ping(HttpServletResponse response) {
        response.setHeader("X-Upstream-Instance", instanceId);
        return Map.of(
                "service", "unibook-api",
                "instanceId", instanceId,
                "status", "UP",
                "timestamp", Instant.now().toString());
    }

    @GetMapping("/db-check")
    public Map<String, Object> dbCheck(HttpServletResponse response) {
        response.setHeader("X-Upstream-Instance", instanceId);
        Integer rowCount = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM system_health_check", Integer.class);
        return Map.of(
                "instanceId", instanceId,
                "database", "postgresql",
                "healthCheckRows", rowCount != null ? rowCount : 0,
                "timestamp", Instant.now().toString());
    }
}
