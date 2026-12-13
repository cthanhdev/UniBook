package com.unibook.lab.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.dto.listing.CreateListingRequestDto;
import com.unibook.lab.dto.listing.ListingImageInputDto;
import com.unibook.lab.dto.listing.ListingStatePatchDto;
import com.unibook.lab.dto.listing.PermanentDeleteRequestDto;
import com.unibook.lab.dto.listing.PublishListingResponseDto;
import com.unibook.lab.dto.listing.StorefrontListingDto;
import com.unibook.lab.dto.listing.StorefrontPhotoDto;
import com.unibook.lab.dto.listing.UpdateListingRequestDto;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingImage;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.security.AuthenticatedUser;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Handles verified textbook listing creation (`POST /api/v1/listings`) and owner edits (`PATCH /api/v1/listings/{id}`).
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class ListingManageService {

    private static final Pattern COURSE_CODE_PATTERN = Pattern.compile("^[A-Z0-9]{4,16}$");
    private static final Pattern LISTING_OBJECT_KEY_PATTERN =
            Pattern.compile("^listings/[0-9a-fA-F-]{36}/\\d{4}-\\d{2}/[A-Za-z0-9_-]+\\.(webp|jpg|png)$");
    private static final List<String> PALETTES = List.of("blue", "mint", "peach", "sand", "neutral");
    private static final int MIN_SELL_PRICE_VND = 1000;
    private static final int MIN_SWAP_DELTA_VND = -15000;
    private static final int MAX_SWAP_DELTA_VND = 15000;
    private static final int MIN_CONDITION_PERCENT = 50;
    private static final int MAX_CONDITION_PERCENT = 100;
    private static final int MAX_IMAGES = 6;

    private final ListingRepository listingRepository;
    private final ListingImageRepository listingImageRepository;
    private final FavoriteRepository favoriteRepository;
    private final CampusRepository campusRepository;
    private final UserRepository userRepository;
    private final UserNextSemesterCourseRepository nextSemesterCourseRepository;
    private final AuthService authService;
    private final BookDetailService bookDetailService;
    private final MinioStorageService minioStorageService;
    private final ObjectMapper objectMapper;

    public ListingManageService(
            ListingRepository listingRepository,
            ListingImageRepository listingImageRepository,
            FavoriteRepository favoriteRepository,
            CampusRepository campusRepository,
            UserRepository userRepository,
            UserNextSemesterCourseRepository nextSemesterCourseRepository,
            AuthService authService,
            BookDetailService bookDetailService,
            MinioStorageService minioStorageService,
            ObjectMapper objectMapper
    ) {
        this.listingRepository = listingRepository;
        this.listingImageRepository = listingImageRepository;
        this.favoriteRepository = favoriteRepository;
        this.campusRepository = campusRepository;
        this.userRepository = userRepository;
        this.nextSemesterCourseRepository = nextSemesterCourseRepository;
        this.authService = authService;
        this.bookDetailService = bookDetailService;
        this.minioStorageService = minioStorageService;
        this.objectMapper = objectMapper;
    }

    public PublishListingResponseDto createListing(UUID userId, CreateListingRequestDto request) {
        User seller = authService.requireVerifiedUser(userId);
        if (request == null) {
            throw ApiException.validation("Thiếu thông tin tin đăng.", Map.of("request", "Dữ liệu gửi lên không được rỗng."));
        }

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
                seller.getId(),
                null,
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
        String highlightLabel = formatHighlightLabel(highlightTags);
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
        if (listing.getStatus() == ListingStatus.SOLD) {
            throw ApiException.conflict("Tin đăng đã bán/đổi. Vui lòng mở bán lại trước khi chỉnh sửa.");
        }
        if (listing.isHasActiveDeal()) {
            throw ApiException.conflict("Tin đăng đang có giao dịch diễn ra, không thể chỉnh sửa lúc này.");
        }
        if (request == null) {
            throw ApiException.validation("Thiếu thông tin cập nhật.", Map.of("request", "Dữ liệu gửi lên không được rỗng."));
        }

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
                seller.getId(),
                listing.getId(),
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
            listing.setHighlightLabel(formatHighlightLabel(highlightTags));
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
            Set<String> newKeys = new HashSet<>();
            for (ListingImageInputDto img : request.images()) {
                if (img != null && img.objectKey() != null && !img.objectKey().isBlank()) {
                    newKeys.add(img.objectKey().trim());
                }
            }
            List<String> removedKeys = listingImageRepository
                    .findAllByListingIdOrderBySortOrderAsc(listing.getId())
                    .stream()
                    .map(ListingImage::getObjectKey)
                    .filter(k -> k != null && !k.isBlank() && !newKeys.contains(k))
                    .toList();

            listingImageRepository.deleteAllByListingId(listing.getId());
            listingImageRepository.flush();
            saveListingImages(listing, request.images());
            scheduleRemovedObjectsCleanup(removedKeys);
        }

        AuthenticatedUser principal = new AuthenticatedUser(seller.getId(), null, seller.getEmail(), seller.isVerified());
        return bookDetailService.buildDetailDto(listing, principal, listing.getViewsCount());
    }

    private void scheduleRemovedObjectsCleanup(List<String> removedKeys) {
        if (removedKeys == null || removedKeys.isEmpty()) {
            return;
        }
        String publicBucket = minioStorageService.getPublicBucket();
        Runnable cleanup = () -> {
            for (String key : removedKeys) {
                minioStorageService.deleteObject(publicBucket, key);
            }
        };
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    cleanup.run();
                }
            });
        } else {
            cleanup.run();
        }
    }

    private ValidatedListingFields validateModeAndCondition(
            UUID sellerId,
            UUID currentListingId,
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
                String expectedPrefix = "listings/" + sellerId + "/";
                Set<String> seenKeys = new HashSet<>();
                for (int i = 0; i < images.size(); i++) {
                    ListingImageInputDto img = images.get(i);
                    String key = img == null || img.objectKey() == null ? "" : img.objectKey().trim();
                    if (key.isEmpty() || !LISTING_OBJECT_KEY_PATTERN.matcher(key).matches()) {
                        fieldErrors.put(
                                "images[" + i + "].objectKey",
                                "Đường dẫn ảnh không hợp lệ (cần thuộc listings/<userId>/YYYY-MM/...)."
                        );
                    } else if (!key.startsWith(expectedPrefix)) {
                        fieldErrors.put(
                                "images[" + i + "].objectKey",
                                "Bạn không có quyền sử dụng ảnh thuộc tài khoản khác."
                        );
                    } else if (!seenKeys.add(key)) {
                        fieldErrors.put(
                                "images[" + i + "].objectKey",
                                "Ảnh bị trùng lặp trong cùng tin đăng."
                        );
                    } else {
                        boolean alreadyUsed = currentListingId == null
                                ? listingImageRepository.existsByObjectKey(key)
                                : listingImageRepository.existsByObjectKeyAndListingIdNot(key, currentListingId);
                        if (alreadyUsed) {
                            fieldErrors.put(
                                    "images[" + i + "].objectKey",
                                    "Ảnh này đã được gắn với một tin đăng khác."
                            );
                        }
                    }
                }
            }
        }

        return new ValidatedListingFields(mode, effectivePriceVnd, effectiveSwapTarget, effectiveSwapDelta, safeCondition);
    }

    private void saveListingImages(Listing listing, List<ListingImageInputDto> inputs) {
        String publicBucket = minioStorageService.getPublicBucket();
        boolean hasExplicitCover = inputs.stream().anyMatch(i -> Boolean.TRUE.equals(i.isCover()));
        boolean coverAssigned = false;
        List<ListingImage> entities = new ArrayList<>(inputs.size());

        for (int i = 0; i < inputs.size(); i++) {
            ListingImageInputDto input = inputs.get(i);
            String objectKey = input.objectKey().trim();
            boolean wantsCover = hasExplicitCover ? Boolean.TRUE.equals(input.isCover()) : i == 0;
            boolean isCover = wantsCover && !coverAssigned;
            if (isCover) {
                coverAssigned = true;
            }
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

    private String formatHighlightLabel(List<String> highlightTags) {
        if (highlightTags == null || highlightTags.isEmpty()) {
            return "Chưa viết";
        }
        if (highlightTags.size() == 1) {
            return "Ít đánh dấu (1 mục)";
        }
        return "Highlight " + highlightTags.size() + " mục";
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

    @Transactional(readOnly = true)
    public List<StorefrontListingDto> getMyStorefront(UUID userId, ListingStatus statusFilter) {
        if (!userRepository.existsById(userId)) {
            throw ApiException.unauthorized("Tài khoản không tồn tại hoặc phiên không hợp lệ.");
        }
        List<Listing> listings = statusFilter == null
                ? listingRepository.findAllBySellerIdOrderByCreatedAtDesc(userId)
                : listingRepository.findAllBySellerIdAndStatusOrderByCreatedAtDesc(userId, statusFilter);
        return toStorefrontDtos(listings);
    }

    public StorefrontListingDto patchListingState(UUID userId, UUID listingId, ListingStatePatchDto request) {
        Listing listing = requireOwnedListing(userId, listingId);
        authService.requireVerifiedUser(userId);

        if (request == null || (request.hidden() == null && request.sold() == null)) {
            throw ApiException.validation(
                    "Vui lòng truyền trạng thái cần cập nhật (hidden hoặc sold).",
                    Map.of("state", "Cần ít nhất một trường hidden hoặc sold.")
            );
        }
        if (listing.getStatus() == ListingStatus.TRASH) {
            throw ApiException.validation(
                    "Tin đăng đang ở trong Thùng rác. Hãy khôi phục trước khi đổi trạng thái.",
                    Map.of("status", "Không thể đổi trạng thái trực tiếp từ TRASH.")
            );
        }

        if (request.sold() != null) {
            if (Boolean.TRUE.equals(request.sold())) {
                listing.setStatus(ListingStatus.SOLD);
                listing.setHidden(false);
            } else {
                if (listing.getStatus() != ListingStatus.SOLD && listing.isHasActiveDeal()) {
                    throw ApiException.conflict(
                            "Tin đăng đang có thỏa thuận Meetup/COD hoặc Đổi sách đang diễn ra."
                    );
                }
                listing.setStatus(ListingStatus.ACTIVE);
                listing.setHidden(false);
                listing.setHasActiveDeal(false);
            }
        } else if (request.hidden() != null && listing.getStatus() == ListingStatus.SOLD) {
            throw ApiException.conflict("Không thể ẩn hoặc hiện tin đăng đã bán/đổi.");
        }

        if (request.hidden() != null && listing.getStatus() != ListingStatus.SOLD) {
            listing.setHidden(request.hidden());
        }

        listing = listingRepository.save(listing);
        return toStorefrontDtos(List.of(listing)).getFirst();
    }

    public StorefrontListingDto softDeleteListing(UUID userId, UUID listingId) {
        Listing listing = requireOwnedListing(userId, listingId);
        authService.requireVerifiedUser(userId);

        if (listing.isHasActiveDeal()) {
            throw ApiException.conflict(
                    "Tin đăng đang có thỏa thuận Meetup/COD hoặc Đổi sách đang diễn ra. Hãy hoàn tất hoặc hủy kèo trước khi xóa."
            );
        }

        if (listing.getStatus() != ListingStatus.TRASH) {
            Instant now = Instant.now();
            listing.setPreviousStatus(listing.getStatus());
            listing.setStatus(ListingStatus.TRASH);
            listing.setHidden(false);
            listing.setDeletedAt(now);
            listing.setTrashExpiresAt(now.plus(30, ChronoUnit.DAYS));
            listing = listingRepository.save(listing);
        }
        return toStorefrontDtos(List.of(listing)).getFirst();
    }

    public StorefrontListingDto restoreListing(UUID userId, UUID listingId) {
        Listing listing = requireOwnedListing(userId, listingId);
        authService.requireVerifiedUser(userId);

        if (listing.getStatus() != ListingStatus.TRASH) {
            throw ApiException.validation(
                    "Chỉ có thể khôi phục tin đăng đang nằm trong Thùng rác.",
                    Map.of("status", "Trạng thái hiện tại không phải TRASH.")
            );
        }
        if (listing.getTrashExpiresAt() != null && listing.getTrashExpiresAt().isBefore(Instant.now())) {
            throw ApiException.conflict("Tin đăng trong Thùng rác đã quá hạn 30 ngày và không thể khôi phục.");
        }

        ListingStatus targetStatus = listing.getPreviousStatus() == ListingStatus.SOLD
                ? ListingStatus.SOLD
                : ListingStatus.ACTIVE;
        listing.setStatus(targetStatus);
        listing.setPreviousStatus(null);
        listing.setHidden(false);
        listing.setDeletedAt(null);
        listing.setTrashExpiresAt(null);
        listing = listingRepository.save(listing);
        return toStorefrontDtos(List.of(listing)).getFirst();
    }

    public void permanentDeleteListing(UUID userId, UUID listingId, PermanentDeleteRequestDto request) {
        Listing listing = requireOwnedListing(userId, listingId);
        authService.requireVerifiedUser(userId);

        if (listing.getStatus() != ListingStatus.TRASH) {
            throw ApiException.validation(
                    "Tin đăng phải được chuyển vào Thùng rác trước khi xóa vĩnh viễn.",
                    Map.of("status", "Trạng thái hiện tại không phải TRASH.")
            );
        }

        String confirmCode = request == null || request.confirmCourseCode() == null
                ? ""
                : request.confirmCourseCode().trim();
        if (!listing.getCourseCode().equalsIgnoreCase(confirmCode)) {
            throw ApiException.validation(
                    "Mã môn học xác nhận chưa khớp với tin đăng.",
                    Map.of("confirmCourseCode", "Vui lòng nhập chính xác mã môn " + listing.getCourseCode() + ".")
            );
        }

        List<ListingImage> images = listingImageRepository.findAllByListingIdOrderBySortOrderAsc(listingId);
        String publicBucket = minioStorageService.getPublicBucket();
        for (ListingImage img : images) {
            if (img.getObjectKey() != null && !img.getObjectKey().isBlank()) {
                minioStorageService.deleteObject(publicBucket, img.getObjectKey());
            }
        }

        favoriteRepository.deleteAllByListingId(listingId);
        listingImageRepository.deleteAll(images);
        listingImageRepository.flush();
        listingRepository.delete(listing);
    }

    @Scheduled(cron = "0 0 3 * * *")
    public int purgeExpiredTrashListings() {
        Instant now = Instant.now();
        List<Listing> expired = listingRepository.findAllByStatusAndTrashExpiresAtBefore(ListingStatus.TRASH, now);
        if (expired.isEmpty()) {
            return 0;
        }
        String publicBucket = minioStorageService.getPublicBucket();
        for (Listing listing : expired) {
            List<ListingImage> images = listingImageRepository.findAllByListingIdOrderBySortOrderAsc(listing.getId());
            for (ListingImage img : images) {
                if (img.getObjectKey() != null && !img.getObjectKey().isBlank()) {
                    minioStorageService.deleteObject(publicBucket, img.getObjectKey());
                }
            }
            favoriteRepository.deleteAllByListingId(listing.getId());
            listingImageRepository.deleteAll(images);
            listingImageRepository.flush();
            listingRepository.delete(listing);
        }
        return expired.size();
    }

    @Transactional(readOnly = true)
    public List<StorefrontListingDto> toStorefrontDtos(List<Listing> listings) {
        if (listings.isEmpty()) {
            return List.of();
        }
        List<UUID> listingIds = listings.stream().map(Listing::getId).toList();

        Map<UUID, Integer> likesMap = new LinkedHashMap<>();
        for (Object[] row : favoriteRepository.countByListingIds(listingIds)) {
            if (row[0] instanceof UUID id && row[1] instanceof Number count) {
                likesMap.put(id, count.intValue());
            }
        }

        Map<UUID, List<StorefrontPhotoDto>> photosMap = new LinkedHashMap<>();
        for (ListingImage img : listingImageRepository.findAllByListingIdInOrderBySortOrderAsc(listingIds)) {
            photosMap.computeIfAbsent(img.getListing().getId(), ignored -> new ArrayList<>())
                    .add(new StorefrontPhotoDto(
                            img.getId(),
                            img.getChipSummary(),
                            img.getObjectKey(),
                            img.getPublicUrl(),
                            img.isCover()
                    ));
        }

        Instant now = Instant.now();
        List<StorefrontListingDto> result = new ArrayList<>(listings.size());
        for (Listing l : listings) {
            int daysRemaining = computeDaysRemainingInTrash(l, now);
            String caption = switch (l.getStatus()) {
                case TRASH -> "Còn " + daysRemaining + " ngày trước khi xóa vĩnh viễn";
                case SOLD -> "Đã hoàn tất giao dịch";
                case DRAFT -> "Bản nháp chưa đăng công khai";
                case ACTIVE -> l.isHidden()
                        ? "Đang tạm ẩn khỏi trang Khám phá"
                        : (l.isHasActiveDeal() ? "Đang có thỏa thuận giao dịch" : "Đang mở bán công khai");
            };
            String completedRating = null;
            if (l.getStatus() == ListingStatus.SOLD) {
                User seller = l.getSeller();
                if (seller.getReviewCount() > 0 && seller.getRatingAvg() > 0.0) {
                    completedRating = String.format(Locale.ROOT, "Xem đánh giá %.1f ★", seller.getRatingAvg());
                }
            }
            List<String> highlightTags = parseJsonList(l.getHighlightTagsJson());
            List<StorefrontPhotoDto> photos = photosMap.getOrDefault(l.getId(), List.of());

            result.add(new StorefrontListingDto(
                    l.getId(),
                    l.getCourseCode(),
                    l.getTitle(),
                    l.getPaletteName(),
                    l.getMode(),
                    l.getPriceVnd(),
                    l.getConditionPercent(),
                    l.getStatus().name(),
                    l.getHighlightLabel(),
                    l.getFreebieDescription(),
                    l.getViewsCount(),
                    likesMap.getOrDefault(l.getId(), 0),
                    l.isHidden(),
                    l.isHasActiveDeal(),
                    daysRemaining,
                    caption,
                    completedRating,
                    photos,
                    highlightTags
            ));
        }
        return result;
    }

    private Listing requireOwnedListing(UUID userId, UUID listingId) {
        Listing listing = listingRepository.findById(listingId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tin đăng.", listingId.toString()));
        if (!listing.getSeller().getId().equals(userId)) {
            throw ApiException.forbidden("Bạn không có quyền thao tác trên tin đăng của người khác.");
        }
        return listing;
    }

    private int computeDaysRemainingInTrash(Listing listing, Instant now) {
        if (listing.getStatus() != ListingStatus.TRASH || listing.getTrashExpiresAt() == null) {
            return 30;
        }
        long hoursLeft = Math.max(0L, Duration.between(now, listing.getTrashExpiresAt()).toHours());
        return (int) Math.min(30L, (hoursLeft + 23L) / 24L);
    }

    private List<String> parseJsonList(String json) {
        if (json == null || json.isBlank()) {
            return List.of();
        }
        try {
            return objectMapper.readValue(json, new TypeReference<>() {});
        } catch (Exception ex) {
            return List.of();
        }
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
