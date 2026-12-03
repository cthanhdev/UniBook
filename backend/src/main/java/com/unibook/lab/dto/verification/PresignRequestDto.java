package com.unibook.lab.dto.verification;

import jakarta.validation.constraints.NotBlank;

public record PresignRequestDto(
        @NotBlank(message = "Tên tệp không được để trống.") String fileName,
        @NotBlank(message = "Content-Type không được để trống.") String contentType
) {
}
