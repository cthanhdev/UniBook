package com.unibook.lab.dto.verification;

import jakarta.validation.constraints.NotNull;
import java.util.List;

public record NextSemesterSettingsDto(
        @NotNull(message = "Danh sách mã môn học không được null.") List<String> courseCodes,
        Boolean autoNotifyNewMatches,
        Boolean notifyFreebieMatches
) {
}
