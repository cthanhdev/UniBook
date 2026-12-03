package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

@Entity
@Table(
        name = "campuses",
        indexes = @Index(name = "idx_campus_univ", columnList = "university_id")
)
public class Campus {

    @Id
    @Column(length = 32)
    private String id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "university_id", nullable = false)
    private University university;

    @Column(name = "short_label", nullable = false, length = 48)
    private String shortLabel;

    @Column(name = "full_name", nullable = false, length = 160)
    private String fullName;

    @Column(name = "is_new_launch_empty", nullable = false)
    private boolean newLaunchEmpty = false;

    protected Campus() {
    }

    public Campus(String id, University university, String shortLabel, String fullName, boolean newLaunchEmpty) {
        this.id = id;
        this.university = university;
        this.shortLabel = shortLabel;
        this.fullName = fullName;
        this.newLaunchEmpty = newLaunchEmpty;
    }

    public String getId() {
        return id;
    }

    public University getUniversity() {
        return university;
    }

    public String getShortLabel() {
        return shortLabel;
    }

    public String getFullName() {
        return fullName;
    }

    public boolean isNewLaunchEmpty() {
        return newLaunchEmpty;
    }
}
