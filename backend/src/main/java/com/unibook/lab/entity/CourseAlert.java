package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import java.time.Instant;

@Entity
@Table(
        name = "course_alerts",
        uniqueConstraints = @UniqueConstraint(
                name = "uk_course_alert_user_code",
                columnNames = {"user_id", "course_code"}
        )
)
public class CourseAlert {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(name = "course_code", nullable = false, length = 16)
    private String courseCode;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected CourseAlert() {
    }

    public CourseAlert(User user, String courseCode) {
        this.user = user;
        this.courseCode = courseCode;
    }

    @PrePersist
    void prePersist() {
        if (this.createdAt == null) {
            this.createdAt = Instant.now();
        }
    }

    public Long getId() {
        return id;
    }

    public User getUser() {
        return user;
    }

    public String getCourseCode() {
        return courseCode;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
