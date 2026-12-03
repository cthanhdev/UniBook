package com.unibook.lab.dto.auth;

import com.unibook.lab.entity.OtpMode;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record OtpRequestDto(
        @NotNull(message = "Chế độ xác thực không được để trống.")
        OtpMode mode,
        @NotBlank(message = "Vui lòng chọn trường đại học.")
        String universityId,
        @NotBlank(message = "Vui lòng nhập email .edu.vn.")
        String email,
        @NotBlank(message = "Vui lòng nhập MSSV.")
        String mssv
) {
}
