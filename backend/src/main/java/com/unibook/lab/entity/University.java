package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;

@Entity
@Table(
        name = "universities",
        indexes = @Index(name = "idx_univ_supported", columnList = "is_supported")
)
public class University {

    @Id
    @Column(length = 32)
    private String id;

    @Column(nullable = false, length = 160)
    private String name;

    @Column(name = "short_code", nullable = false, length = 24)
    private String shortCode;

    @Column(name = "allowed_email_domain", nullable = false, length = 80)
    private String allowedEmailDomain;

    @Column(name = "is_supported", nullable = false)
    private boolean supported = true;

    protected University() {
    }

    public University(String id, String name, String shortCode, String allowedEmailDomain, boolean supported) {
        this.id = id;
        this.name = name;
        this.shortCode = shortCode;
        this.allowedEmailDomain = allowedEmailDomain;
        this.supported = supported;
    }

    public String getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public String getShortCode() {
        return shortCode;
    }

    public String getAllowedEmailDomain() {
        return allowedEmailDomain;
    }

    public boolean isSupported() {
        return supported;
    }
}
