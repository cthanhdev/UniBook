package com.unibook.lab.dto.book;

import java.util.UUID;

public record HighlightPageDto(
        UUID id,
        String pageNumberLabel,
        String chapterLabel,
        String chipSummary,
        String sectionTitle,
        String excerptText,
        String highlightNotePeach,
        String highlightFormulaSand,
        String formulaAsideNote,
        String marginHandwrittenNote,
        String cameraCaptureSummary,
        String footerCredit,
        boolean isCover,
        String publicUrl
) {
}
