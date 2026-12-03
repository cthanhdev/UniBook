package com.unibook.lab.dto.auth;

import java.util.UUID;

public record AuthStudentDto(
        UUID studentId,
        String fullName,
        String cohort,
        String universityId,
        String universityName,
        String email,
        String mssv,
        boolean isVerified
) {
}
