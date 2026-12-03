package com.unibook.lab.controller;

import com.unibook.lab.service.MinioStorageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.Arrays;
import java.util.Map;
import org.springframework.core.env.Environment;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
@Tag(name = "Health", description = "System health & MinIO readiness")
public class HealthController {

    private final Environment environment;
    private final MinioStorageService minioStorageService;

    public HealthController(Environment environment, MinioStorageService minioStorageService) {
        this.environment = environment;
        this.minioStorageService = minioStorageService;
    }

    @GetMapping("/health")
    @Operation(summary = "Check application & MinIO bucket readiness")
    public Map<String, Object> health() {
        String activeProfile = Arrays.stream(environment.getActiveProfiles())
                .findFirst()
                .orElse("default");
        return Map.of(
                "status", "UP",
                "profile", activeProfile,
                "storageReady", minioStorageService.isStorageReady());
    }
}
