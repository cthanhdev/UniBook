package com.unibook.lab.dto.verification;

import com.unibook.lab.dto.auth.AuthStudentDto;

public record CancelIdCardResponseDto(
        String outcome,
        AuthStudentDto verifiedStudent
) {
}
