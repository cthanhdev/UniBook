import '../domain/auth_repository.dart';

/// OS-agnostic mock implementation of [StudentIdCardPickerAdapter] (`ADR-0001`).
///
/// MOCK-API [M-AUTH-06]: Giả lập chọn/chụp mặt trước Thẻ sinh viên và tự động
/// che mờ vùng số CCCD / Ngày sinh (`SEC-01`) không cần quyền camera native.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-06
class MockStudentIdCardPickerAdapter implements StudentIdCardPickerAdapter {
  int _pickSeq = 0;

  @override
  Future<PickedIdCardPhoto?> pickOrCaptureFrontCard({
    required bool applyPrivacyMask,
  }) async {
    _pickSeq += 1;
    return PickedIdCardPhoto(
      id: 'id-card-photo-$_pickSeq',
      fileName: 'the-sinh-vien-front-$_pickSeq.webp',
      sizeKb: 420,
      capturedAt: DateTime.now(),
      autoMaskApplied: applyPrivacyMask,
      isMockSample: true,
    );
  }
}
