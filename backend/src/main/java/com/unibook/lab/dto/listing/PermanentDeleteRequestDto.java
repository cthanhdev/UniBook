package com.unibook.lab.dto.listing;

import jakarta.validation.constraints.NotBlank;

public record PermanentDeleteRequestDto(
        @NotBlank(message = "Vui lòng nhập mã môn học để xác nhận xóa vĩnh viễn.")
        String confirmCourseCode
) {
}
