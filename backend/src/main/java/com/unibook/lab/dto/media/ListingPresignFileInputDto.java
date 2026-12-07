package com.unibook.lab.dto.media;

import jakarta.validation.constraints.NotBlank;

public record ListingPresignFileInputDto(
        @NotBlank(message = "Thiếu tên tệp ảnh.")
        String fileName,
        @NotBlank(message = "Thiếu định dạng MIME của ảnh.")
        String contentType,
        boolean isCover
) {
}
