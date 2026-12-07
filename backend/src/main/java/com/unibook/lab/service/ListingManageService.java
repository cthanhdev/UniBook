package com.unibook.lab.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.dto.listing.CreateListingRequestDto;
import com.unibook.lab.dto.listing.ListingImageInputDto;
import com.unibook.lab.dto.listing.PublishListingResponseDto;
import com.unibook.lab.dto.listing.UpdateListingRequestDto;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingImage;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.security.AuthenticatedUser;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Handles verified textbook listing creation (`POST /api/v1/listings`) and owner edits (`PATCH /api/v1/listings/{id}`).
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class ListingManageService {

    private static final Pattern COURSE_CODE_PATTERN = Pattern.compile("^[A-Z0-9]{4,16}$");
    private static final Pattern LISTING_OBJECT_KEY_PATTERN =
            Pattern.compile("^listings/\\d{4}-\\d{2}/[A-Za-z0-9_-]+\\.(webp|jpg|png)$");
    private static final List<String> PALETTES = List.of("blue", "mint", "peach", "sand", "neutral");
    private static final int MIN_SELL_PRICE_VND = 1000;
    private static final int MIN_SWAP_DELTA_VND = -15000;
    private static final int MAX_SWAP_DELTA_VND = 15000;
    private static final int MIN_CONDITION_PERCENT = 50;
    private static final int MAX_CONDITION_PERCENT = 100;
    private static final int MAX_IMAGES = 6;

    private final ListingRepository listingRepository;
    private final ListingImageRepository listingImageRepository;
    private final CampusRepository campusRepository;
    private final UserNextSemesterCourseRepository nextSemesterCourseRepository;
    private final AuthService authService;
    private final BookDetailService bookDetailService;
    private final MinioStorageService minioStorageService;
    private final ObjectMapper objectMapper;

    public ListingManageService(
            ListingRepository listingRepository,
            ListingImageRepository listingImageRepository,
            CampusRepository campusRepository,
            UserNextSemesterCourseRepository nextSemesterCourseRepository,
            AuthService authService,
            BookDetailService bookDetailService,
            MinioStorageService minioStorageService,
            ObjectMapper objectMapper
    ) {
        this.listingRepository = listingRepository;
        this.listingImageRepository = listingImageRepository;
        this.campusRepository = campusRepository;
        this.nextSemesterCourseRepository = nextSemesterCourseRepository;
        this.authService = authService;
        this.bookDetailService = bookDetailService;
        this.minioStorageService = minioStorageService;
        this.objectMapper = objectMapper;
    }

    public PublishListingResponseDto createListing(UUID userId, CreateListingRequestDto request) {
        User seller = authService.requireVerifiedUser(userId);

        Map<String, String> fieldErrors = new LinkedHashMap<>();
        String courseCode = request.courseCode() == null ? "" : request.courseCode().trim().toUpperCase(Locale.ROOT);
        if (!COURSE_CODE_PATTERN.matcher(courseCode).matches()) {
            fieldErrors.put("courseCode", "Mã môn phải gồm 4-16 ký tự chữ hoặc số (VD: MT1005).");
        }

        String title = request.title() == null ? "" : request.title().trim();
        if (title.length() < 3 || title.length() > 200) {
            fieldErrors.put("title", "Tiêu đề sách phải từ 3 đến 200 ký tự.");
        }

        ValidatedListingFields validated = validateModeAndCondition(
                request.mode(),
                request.priceVnd(),
                request.swapTargetCourse(),
                request.swapDeltaVnd(),
                request.conditionPercent(),
                request.images(),
                true,
                fieldErrors
        );

        if (!fieldErrors.isEmpty()) {
            throw ApiException.validation("Thông tin tin đăng chưa hợp lệ.", fieldErrors);
        }

        Campus campus = resolveCampus(seller, request.campusSpotIds());
        List<String> highlightTags = normalizeStrings(request.highlightTags());
        List<String> handoffSpots = resolveHandoffSpots(request.campusSpotIds(), campus);
        String conditionNote = normalizeConditionNote(request.conditionNote(), validated.conditionPercent());
        String freebieDescription = normalizeNullableText(request.freebieDescription(), 255);
        String highlightLabel = highlightTags.isEmpty() ? "Chưa viết" : "Highlight " + highlightTags.size() + " mục";
        String palette = PALETTES.get(Math.abs(courseCode.hashCode()) % PALETTES.size());
        String shortTitle = cap(title, 64);
        String subtitle = cap(seller.getUniversity().getShortCode() + " • " + courseCode, 80);
        String publisherTag = cap(seller.getUniversity().getShortCode(), 24);

        Listing listing = new Listing(
                seller,
                campus,
                courseCode,
                title,
                shortTitle,
                subtitle,
                publisherTag,
                palette,
                validated.mode(),
                validated.effectivePriceVnd(),
                null,
                validated.effectiveSwapTarget(),
                validated.effectiveSwapDeltaVnd(),
                validated.conditionPercent(),
                conditionNote,
                highlightLabel,
                toJson(highlightTags),
                freebieDescription,
                toJson(handoffSpots),
                ListingStatus.ACTIVE
        );
        listing = listingRepository.save(listing);

        saveListingImages(listing, request.images());

        int matchedStudents = nextSemesterCourseRepository.countByCourseCodeIgnoreCaseAndUserIdNot(
                courseCode,
                seller.getId()
        );
        String campusLabel = seller.getUniversity().getShortCode() + " • " + campus.getShortLabel();
        return new PublishListingResponseDto(listing.getId(), matchedStudents, campusLabel);
    }

    public BookDetailDto updateListing(UUID userId, UUID listingId, UpdateListingRequestDto request) {
        Listing listing = listingRepository.findById(listingId)
                .filter(l -> l.getStatus() != ListingStatus.TRASH)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tin đăng.", listingId.toString()));

        if (!listing.getSeller().getId().equals(userId)) {
            throw ApiException.forbidden("Bạn không có quyền chỉnh sửa tin đăng của người khác.");
        }
        User seller = authService.requireVerifiedUser(userId);

        Map<String, String> fieldErrors = new LinkedHashMap<>();
        String title = request.title() != null ? request.title().trim() : listing.getTitle();
        if (title.length() < 3 || title.length() > 200) {
            fieldErrors.put("title", "Tiêu đề sách phải từ 3 đến 200 ký tự.");
        }

        ListingMode effectiveMode = request.mode() != null ? request.mode() : listing.getMode();
        Integer effectivePriceInput = request.priceVnd() != null ? request.priceVnd() : listing.getPriceVnd();
        String effectiveSwapTargetInput = request.swapTargetCourse() != null
                ? request.swapTargetCourse()
                : listing.getSwapTargetCourse();
        Integer effectiveSwapDeltaInput = request.swapDeltaVnd() != null
                ? request.swapDeltaVnd()
                : listing.getSwapDeltaVnd();
        Integer effectiveConditionInput = request.conditionPercent() != null
                ? request.conditionPercent()
                : listing.getConditionPercent();

        boolean imagesProvided = request.images() != null;
        ValidatedListingFields validated = validateModeAndCondition(
                effectiveMode,
                effectivePriceInput,
                effectiveSwapTargetInput,
                effectiveSwapDeltaInput,
                effectiveConditionInput,
                request.images(),
                imagesProvided,
                fieldErrors
        );

        if (!fieldErrors.isEmpty()) {
            throw ApiException.validation("Thông tin cập nhật chưa hợp lệ.", fieldErrors);
        }

        listing.setTitle(title);
        listing.setCoverShortTitle(cap(title, 64));
        listing.setMode(validated.mode());
        listing.setPriceVnd(validated.effectivePriceVnd());
        listing.setSwapTargetCourse(validated.effectiveSwapTarget());
        listing.setSwapDeltaVnd(validated.effectiveSwapDeltaVnd());
        listing.setConditionPercent(validated.conditionPercent());

        if (request.conditionNote() != null) {
            listing.setConditionDescription(normalizeConditionNote(request.conditionNote(), validated.conditionPercent()));
        }
        if (request.highlightTags() != null) {
            List<String> highlightTags = normalizeStrings(request.highlightTags());
            listing.setHighlightTagsJson(toJson(highlightTags));
            listing.setHighlightLabel(highlightTags.isEmpty() ? "Chưa viết" : "Highlight " + highlightTags.size() + " mục");
        }
        if (request.freebieDescription() != null) {
            listing.setFreebieDescription(normalizeNullableText(request.freebieDescription(), 255));
        }
        if (request.campusSpotIds() != null && !request.campusSpotIds().isEmpty()) {
            Campus campus = resolveCampus(seller, request.campusSpotIds());
            listing.setCampus(campus);
            listing.setHandoffSpotsJson(toJson(resolveHandoffSpots(request.campusSpotIds(), campus)));
        }

        listing = listingRepository.save(listing);

        if (imagesProvided) {
            listingImageRepository.deleteAllByListingId(listing.getId());
            saveListingImages(listing, request.images());
        }

        AuthenticatedUser principal = new AuthenticatedUser(seller.getId(), null, seller.getEmail(), seller.isVerified());
        return bookDetailService.buildDetailDto(listing, principal, listing.getViewsCount());
    }

    private ValidatedListingFields validateModeAndCondition(
            ListingMode mode,
            Integer rawPriceVnd,
            String rawSwapTargetCourse,
            Integer rawSwapDeltaVnd,
            Integer conditionPercent,
            List<ListingImageInputDto> images,
            boolean validateImages,
            Map<String, String> fieldErrors
    ) {
        int effectivePriceVnd = 0;
        String effectiveSwapTarget = null;
        int effectiveSwapDelta = 0;

        if (mode == null) {
            fieldErrors.put("mode", "Vui lòng chọn hình thức giao dịch (SELL, SWAP hoặc FREEBIE).");
        } else {
            switch (mode) {
                case SELL -> {
                    if (rawPriceVnd == null || rawPriceVnd < MIN_SELL_PRICE_VND) {
                        fieldErrors.put("priceVnd", "Giá bán tối thiểu phải từ 1.000đ.");
                    } else {
                        effectivePriceVnd = rawPriceVnd;
                    }
                }
                case SWAP -> {
                    String swapTarget = rawSwapTargetCourse == null ? "" : rawSwapTargetCourse.trim();
                    if (swapTarget.isEmpty()) {
                        fieldErrors.put("swapTargetCourse", "Vui lòng nhập tên giáo trình hoặc mã môn muốn đổi.");
                    } else {
                        effectiveSwapTarget = cap(swapTarget, 120);
                    }
                    int delta = rawSwapDeltaVnd != null ? rawSwapDeltaVnd : 0;
                    if (delta < MIN_SWAP_DELTA_VND || delta > MAX_SWAP_DELTA_VND) {
                        fieldErrors.put("swapDeltaVnd", "Mức bù trừ trao đổi chỉ trong khoảng -15.000đ đến +15.000đ.");
                    } else {
                        effectiveSwapDelta = delta;
                    }
                }
                case FREEBIE -> {
                    effectivePriceVnd = 0;
                    effectiveSwapTarget = null;
                    effectiveSwapDelta = 0;
                }
            }
        }

        int safeCondition = conditionPercent != null ? conditionPercent : -1;
        if (safeCondition < MIN_CONDITION_PERCENT || safeCondition > MAX_CONDITION_PERCENT) {
            fieldErrors.put("conditionPercent", "Độ mới sách phải nằm trong khoảng 50% đến 100%.");
        }

        if (validateImages) {
            if (images == null || images.isEmpty() || images.size() > MAX_IMAGES) {
                fieldErrors.put("images", "Tin đăng cần tối thiểu 1 ảnh và tối đa 6 ảnh.");
            } else {
                for (int i = 0; i < images.size(); i++) {
                    ListingImageInputDto img = images.get(i);
                    String key = img == null || img.objectKey() == null ? "" : img.objectKey().trim();
                    if (key.isEmpty() || !LISTING_OBJECT_KEY_PATTERN.matcher(key).matches()) {
                        fieldErrors.put(
                                "images[" + i + "].objectKey",
                                "Đường dẫn ảnh không hợp lệ (cần thuộc listings/YYYY-MM/...)."
                        );
                    }
                }
            }
        }

        return new ValidatedListingFields(mode, effectivePriceVnd, effectiveSwapTarget, effectiveSwapDelta, safeCondition);
    }

    private void saveListingImages(Listing listing, List<ListingImageInputDto> inputs) {
        String publicBucket = minioStorageService.getPublicBucket();
        boolean hasExplicitCover = inputs.stream().anyMatch(i -> Boolean.TRUE.equals(i.isCover()));
        List<ListingImage> entities = new ArrayList<>(inputs.size());

        for (int i = 0; i < inputs.size(); i++) {
            ListingImageInputDto input = inputs.get(i);
            String objectKey = input.objectKey().trim();
            boolean isCover = hasExplicitCover ? Boolean.TRUE.equals(input.isCover()) : i == 0;
            String rawLabel = (input.label() == null || input.label().isBlank())
                    ? (isCover ? "Ảnh bìa" : "Trang highlight " + i)
                    : input.label().trim();
            String pageNumberLabel = cap(isCover ? "Bìa trước" : rawLabel, 32);
            String chapterLabel = cap(isCover ? "Ảnh bìa thực tế" : rawLabel, 80);
            String chipSummary = cap(rawLabel, 120);
            String sectionTitle = cap(isCover ? listing.getTitle() : rawLabel, 160);
            String publicUrl = minioStorageService.publicObjectUrl(publicBucket, objectKey);

            entities.add(new ListingImage(
                    listing,
                    objectKey,
                    publicUrl,
                    isCover,
                    i,
                    pageNumberLabel,
                    chapterLabel,
                    chipSummary,
                    sectionTitle,
                    listing.getConditionDescription(),
                    chipSummary,
                    listing.getHighlightLabel(),
                    "Ảnh chụp thực tế từ sinh viên",
                    "",
                    "Tải lên qua MinIO public bucket"
            ));
        }

        listingImageRepository.saveAll(entities);
    }

    private Campus resolveCampus(User seller, List<String> campusSpotIds) {
        if (campusSpotIds != null) {
            for (String spot : campusSpotIds) {
                if (spot == null) {
                    continue;
                }
                String normalized = spot.trim().toLowerCase(Locale.ROOT);
                if (!normalized.isEmpty() && !"cod".equals(normalized) && !"all".equals(normalized)) {
                    Campus found = campusRepository.findById(normalized).orElse(null);
                    if (found != null && found.getUniversity().getId().equals(seller.getUniversity().getId())) {
                        return found;
                    }
                }
            }
        }
        if (seller.getPreferredCampus() != null) {
            return seller.getPreferredCampus();
        }
        return campusRepository.findAllByUniversityIdOrderByIdAsc(seller.getUniversity().getId()).stream()
                .filter(c -> !c.isNewLaunchEmpty())
                .findFirst()
                .orElseGet(() -> campusRepository.findAllByUniversityIdOrderByIdAsc(seller.getUniversity().getId()).stream()
                        .findFirst()
                        .orElseThrow(() -> ApiException.notFound("Không tìm thấy cơ sở trường học.", seller.getUniversity().getId())));
    }

    private List<String> resolveHandoffSpots(List<String> spotIds, Campus campus) {
        List<String> result = new ArrayList<>();
        if (spotIds != null) {
            for (String raw : spotIds) {
                if (raw == null || raw.isBlank()) {
                    continue;
                }
                String normalized = raw.trim().toLowerCase(Locale.ROOT);
                String label = switch (normalized) {
                    case "cs1" -> "Thư viện CS1 (B1)";
                    case "cs2" -> "Căng-tin H6 (CS2)";
                    case "cod" -> "COD đồng kiểm";
                    default -> cap(raw.trim(), 64);
                };
                if (!result.contains(label)) {
                    result.add(label);
                }
            }
        }
        if (result.isEmpty()) {
            result.add(campus.getFullName());
        }
        return result;
    }

    private List<String> normalizeStrings(List<String> rawItems) {
        if (rawItems == null) {
            return List.of();
        }
        List<String> clean = new ArrayList<>();
        for (String item : rawItems) {
            if (item != null && !item.isBlank()) {
                clean.add(cap(item.trim(), 80));
            }
        }
        return clean;
    }

    private String normalizeConditionNote(String note, int conditionPercent) {
        if (note == null || note.isBlank()) {
            return "Độ mới ước lượng " + conditionPercent + "%, giữ gìn sạch sẽ.";
        }
        return note.trim();
    }

    private String normalizeNullableText(String value, int maxLen) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return cap(value.trim(), maxLen);
    }

    private String cap(String text, int maxLen) {
        return text.length() <= maxLen ? text : text.substring(0, maxLen);
    }

    private String toJson(List<String> values) {
        try {
            return objectMapper.writeValueAsString(values);
        } catch (Exception ex) {
            return "[]";
        }
    }

    private record ValidatedListingFields(
            ListingMode mode,
            int effectivePriceVnd,
            String effectiveSwapTarget,
            int effectiveSwapDeltaVnd,
            int conditionPercent
    ) {
    }
}
