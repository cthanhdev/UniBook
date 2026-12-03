package com.unibook.lab.dto.verification;

import jakarta.validation.constraints.NotBlank;

public record IdCardSubmitRequestDto(
        @NotBlank(message = "Vui lòng chọn trường đại học.") String universityId,
        @NotBlank(message = "Vui lòng nhập họ tên trên thẻ sinh viên.") String fullName,
        @NotBlank(message = "Vui lòng nhập MSSV.") String mssv,
        @NotBlank(message = "Thiếu khóa ảnh thẻ sinh viên đã tải lên.") String maskedCardObjectKey,
        Boolean autoMaskApplied,
        String deviceName
) {
}
