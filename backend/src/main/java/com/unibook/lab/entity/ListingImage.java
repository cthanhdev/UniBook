package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(
        name = "listing_images",
        indexes = @Index(name = "idx_limg_listing_sort", columnList = "listing_id, sort_order")
)
public class ListingImage {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "listing_id", nullable = false)
    private Listing listing;

    @Column(name = "object_key", length = 255, unique = true)
    private String objectKey;

    @Column(name = "public_url", length = 500)
    private String publicUrl;

    @Column(name = "is_cover", nullable = false)
    private boolean cover = false;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder = 0;

    @Column(name = "page_number_label", nullable = false, length = 32)
    private String pageNumberLabel;

    @Column(name = "chapter_label", nullable = false, length = 80)
    private String chapterLabel;

    @Column(name = "chip_summary", nullable = false, length = 120)
    private String chipSummary;

    @Column(name = "section_title", nullable = false, length = 160)
    private String sectionTitle;

    @Column(name = "excerpt_text", nullable = false, columnDefinition = "TEXT")
    private String excerptText;

    @Column(name = "highlight_note_peach", nullable = false, length = 255)
    private String highlightNotePeach;

    @Column(name = "highlight_formula_sand", nullable = false, length = 255)
    private String highlightFormulaSand;

    @Column(name = "formula_aside_note", nullable = false, length = 255)
    private String formulaAsideNote;

    @Column(name = "margin_handwritten_note", nullable = false, length = 255)
    private String marginHandwrittenNote;

    @Column(name = "camera_capture_summary", nullable = false, length = 255)
    private String cameraCaptureSummary;

    protected ListingImage() {
    }

    public ListingImage(
            Listing listing,
            String objectKey,
            String publicUrl,
            boolean cover,
            int sortOrder,
            String pageNumberLabel,
            String chapterLabel,
            String chipSummary,
            String sectionTitle,
            String excerptText,
            String highlightNotePeach,
            String highlightFormulaSand,
            String formulaAsideNote,
            String marginHandwrittenNote,
            String cameraCaptureSummary
    ) {
        this.listing = listing;
        this.objectKey = objectKey;
        this.publicUrl = publicUrl;
        this.cover = cover;
        this.sortOrder = sortOrder;
        this.pageNumberLabel = pageNumberLabel;
        this.chapterLabel = chapterLabel;
        this.chipSummary = chipSummary;
        this.sectionTitle = sectionTitle;
        this.excerptText = excerptText;
        this.highlightNotePeach = highlightNotePeach;
        this.highlightFormulaSand = highlightFormulaSand;
        this.formulaAsideNote = formulaAsideNote;
        this.marginHandwrittenNote = marginHandwrittenNote;
        this.cameraCaptureSummary = cameraCaptureSummary;
    }

    public UUID getId() {
        return id;
    }

    public Listing getListing() {
        return listing;
    }

    public String getObjectKey() {
        return objectKey;
    }

    public String getPublicUrl() {
        return publicUrl;
    }

    public boolean isCover() {
        return cover;
    }

    public int getSortOrder() {
        return sortOrder;
    }

    public String getPageNumberLabel() {
        return pageNumberLabel;
    }

    public String getChapterLabel() {
        return chapterLabel;
    }

    public String getChipSummary() {
        return chipSummary;
    }

    public String getSectionTitle() {
        return sectionTitle;
    }

    public String getExcerptText() {
        return excerptText;
    }

    public String getHighlightNotePeach() {
        return highlightNotePeach;
    }

    public String getHighlightFormulaSand() {
        return highlightFormulaSand;
    }

    public String getFormulaAsideNote() {
        return formulaAsideNote;
    }

    public String getMarginHandwrittenNote() {
        return marginHandwrittenNote;
    }

    public String getCameraCaptureSummary() {
        return cameraCaptureSummary;
    }
}
