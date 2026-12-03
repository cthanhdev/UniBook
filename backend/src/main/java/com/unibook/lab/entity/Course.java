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
        name = "courses",
        indexes = @Index(name = "idx_course_univ", columnList = "university_id")
)
public class Course {

    @Id
    @Column(length = 16)
    private String code;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "university_id", nullable = false)
    private University university;

    @Column(nullable = false, length = 160)
    private String name;

    @Column(nullable = false)
    private int credits;

    @Column(name = "semester_label", nullable = false, length = 64)
    private String semesterLabel;

    @Column(name = "min_price_vnd", nullable = false)
    private int minPriceVnd;

    @Column(name = "max_price_vnd", nullable = false)
    private int maxPriceVnd;

    @Column(name = "suggested_price_vnd", nullable = false)
    private int suggestedPriceVnd;

    protected Course() {
    }

    public Course(
            String code,
            University university,
            String name,
            int credits,
            String semesterLabel,
            int minPriceVnd,
            int maxPriceVnd,
            int suggestedPriceVnd
    ) {
        this.code = code;
        this.university = university;
        this.name = name;
        this.credits = credits;
        this.semesterLabel = semesterLabel;
        this.minPriceVnd = minPriceVnd;
        this.maxPriceVnd = maxPriceVnd;
        this.suggestedPriceVnd = suggestedPriceVnd;
    }

    public String getCode() {
        return code;
    }

    public University getUniversity() {
        return university;
    }

    public String getName() {
        return name;
    }

    public int getCredits() {
        return credits;
    }

    public String getSemesterLabel() {
        return semesterLabel;
    }

    public int getMinPriceVnd() {
        return minPriceVnd;
    }

    public int getMaxPriceVnd() {
        return maxPriceVnd;
    }

    public int getSuggestedPriceVnd() {
        return suggestedPriceVnd;
    }
}
