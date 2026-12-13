package com.unibook.lab.controller;

import com.unibook.lab.dto.media.ListingPresignFileInputDto;
import com.unibook.lab.dto.media.ListingPresignItemDto;
import com.unibook.lab.dto.media.ListingPresignRequestDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.AuthService;
import com.unibook.lab.service.MinioStorageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.time.YearMonth;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Generates MinIO public bucket SigV4 Presigned PUT URLs for verified sellers uploading listing photos.
 */
@RestController
@RequestMapping("/api/v1/media")
@Tag(name = "Media", description = "Public listing photo presign URLs via MinIO")
public class MediaController {

    private static final int PRESIGN_EXPIRY_SECONDS = 300;
    private static final int MAX_FILES_PER_REQUEST = 6;
    private static final Map<String, String> ALLOWED_IMAGE_TYPES = Map.of(
            "image/webp", "webp",
            "image/jpeg", "jpg",
            "image/png", "png"
    );

    private final AuthService authService;
    private final MinioStorageService minioStorageService;

    public MediaController(AuthService authService, MinioStorageService minioStorageService) {
        this.authService = authService;
        this.minioStorageService = minioStorageService;
    }

    @PostMapping("/listings/presign")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Presign up to 6 public MinIO upload URLs for listing photos (M-LIST-02, Verified Gate 403)")
    public List<ListingPresignItemDto> presignListingImages(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @Valid @RequestBody ListingPresignRequestDto request
    ) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        authService.requireVerifiedUser(principal.userId());

        List<ListingPresignFileInputDto> files = request.files();
        if (files == null || files.isEmpty() || files.size() > MAX_FILES_PER_REQUEST) {
            throw ApiException.validation(
                    "Số lượng ảnh tải lên phải từ 1 đến 6 ảnh.",
                    Map.of("files", "Vui lòng chọn từ 1 đến 6 ảnh cho mỗi tin đăng.")
            );
        }

        Map<String, String> fieldErrors = new LinkedHashMap<>();
        List<String> extensions = new ArrayList<>(files.size());
        for (int i = 0; i < files.size(); i++) {
            ListingPresignFileInputDto file = files.get(i);
            String mime = file.contentType().trim().toLowerCase(Locale.ROOT);
            String ext = ALLOWED_IMAGE_TYPES.get(mime);
            if (ext == null) {
                fieldErrors.put("files[" + i + "].contentType", "Chỉ hỗ trợ ảnh WebP, JPEG hoặc PNG.");
            } else {
                extensions.add(ext);
            }
        }
        if (!fieldErrors.isEmpty()) {
            throw ApiException.validation("Định dạng ảnh không được hỗ trợ.", fieldErrors);
        }

        String publicBucket = minioStorageService.getPublicBucket();
        YearMonth ym = YearMonth.now(ZoneOffset.UTC);
        List<ListingPresignItemDto> result = new ArrayList<>(files.size());
        for (int i = 0; i < files.size(); i++) {
            ListingPresignFileInputDto file = files.get(i);
            String ext = extensions.get(i);
            String stem = sanitizeStem(file.fileName(), file.isCover());
            String objectKey = String.format(
                    "listings/%s/%04d-%02d/%s-%s.%s",
                    principal.userId(),
                    ym.getYear(),
                    ym.getMonthValue(),
                    UUID.randomUUID(),
                    stem,
                    ext
            );
            String uploadUrl = minioStorageService.presignPut(publicBucket, objectKey, PRESIGN_EXPIRY_SECONDS);
            String publicUrl = minioStorageService.publicObjectUrl(publicBucket, objectKey);
            result.add(new ListingPresignItemDto(objectKey, uploadUrl, publicUrl, PRESIGN_EXPIRY_SECONDS));
        }
        return result;
    }

    private String sanitizeStem(String fileName, boolean isCover) {
        String raw = fileName == null ? "" : fileName.trim();
        int slashIdx = Math.max(raw.lastIndexOf('/'), raw.lastIndexOf('\\'));
        if (slashIdx >= 0) {
            raw = raw.substring(slashIdx + 1);
        }
        int dotIdx = raw.lastIndexOf('.');
        if (dotIdx > 0) {
            raw = raw.substring(0, dotIdx);
        }
        String normalized = raw.toLowerCase(Locale.ROOT)
                .replaceAll("[^a-z0-9_-]+", "-")
                .replaceAll("^-+|-+$", "");
        if (normalized.isEmpty()) {
            return isCover ? "cover" : "page";
        }
        return normalized.length() > 32 ? normalized.substring(0, 32) : normalized;
    }
}
