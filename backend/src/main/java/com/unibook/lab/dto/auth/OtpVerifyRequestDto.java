package com.unibook.lab.dto.auth;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record OtpVerifyRequestDto(
        @NotNull(message = "Thiếu mã phiên OTP.")
        UUID otpSessionId,
        @NotBlank(message = "Vui lòng nhập mã OTP 6 số.")
        String otpCode,
        String deviceName
) {
}
