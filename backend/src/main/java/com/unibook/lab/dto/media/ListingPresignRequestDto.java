package com.unibook.lab.dto.media;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record ListingPresignRequestDto(
        @NotNull(message = "Danh sách tệp ảnh không được để trống.")
        List<@Valid ListingPresignFileInputDto> files
) {
}
