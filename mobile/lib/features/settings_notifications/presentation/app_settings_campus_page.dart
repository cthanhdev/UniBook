import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/settings_notifications_repository.dart';

/// Covers `08-02` App Settings & Campus Switcher (`CS1` ↔ `CS2`, `2km` radius,
/// Undo `8s` `RB-02` + sync to `DiscoveryController`, `M-SETT-03`).
class AppSettingsCampusPage extends StatelessWidget {
  /// Creates an [AppSettingsCampusPage].
  const AppSettingsCampusPage({
    super.key,
    required this.prefs,
    required this.onBack,
    required this.onSwitchCampus,
    required this.onUndoCampusSwitch,
    required this.onUpdateToggles,
    required this.onOpenSecurity,
    required this.onOpenSafetyCenter,
  });

  final UserAppPreferences prefs;
  final VoidCallback onBack;
  final Future<void> Function(String campusId, String campusName) onSwitchCampus;
  final Future<void> Function() onUndoCampusSwitch;
  final Future<void> Function({
    bool? matchAlertEnabled,
    bool? chatSoundEnabled,
    bool? pushEnabled,
  }) onUpdateToggles;
  final VoidCallback onOpenSecurity;
  final VoidCallback onOpenSafetyCenter;

  static const List<({String id, String name, String subtitle})> _campuses =
      <({String id, String name, String subtitle})>[
    (
      id: 'cs1',
      name: 'Cơ sở 1 (268 Lý Thường Kiệt, Q.10)',
      subtitle: '24 tin đăng quanh bán kính 2km',
    ),
    (
      id: 'cs2',
      name: 'Cơ sở 2 (Khu đô thị ĐHQG, Dĩ An)',
      subtitle: 'Ký túc xá Khu B & Giảng đường H',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Cài đặt',
        onBack: onBack,
      ),
      body: ListView(
        key: const ValueKey<String>('app_settings_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          // Student Hero Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: tokens.brandPrimarySoft,
                  child: Text(
                    'MA',
                    style: text.cardTitle.copyWith(color: tokens.brandPrimary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Nguyễn Minh Anh',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.cardTitle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          UniBookBadge.verifiedStudent('Đã xác minh SV'),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'K22 Khoa KH&KT Máy tính • MSSV 2210482',
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Campus Switcher Card (`CS1` <-> `CS2` 2km)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Cơ sở trường đang hoạt động',
                        style: text.cardTitle,
                      ),
                    ),
                    Text(
                      'Bán kính ${prefs.radiusKm}km',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final c in _campuses) ...<Widget>[
                  InkWell(
                    key: ValueKey<String>('settings_campus_${c.id}'),
                    borderRadius: UniBookRadius.inputBorderRadius,
                    onTap: () async {
                      if (prefs.preferredCampusId == c.id) return;
                      await onSwitchCampus(c.id, c.name);
                      if (context.mounted) {
                        UniBookUndoSnackbar.show(
                          context,
                          message:
                              'Đã đổi sang ${c.id.toUpperCase()} & cập nhật bảng tin.',
                          onUndo: onUndoCampusSwitch,
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: prefs.preferredCampusId == c.id
                            ? tokens.brandPrimarySoft
                            : tokens.surfaceSubtle,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(
                          color: prefs.preferredCampusId == c.id
                              ? tokens.brandPrimary
                              : tokens.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          UniBookIcon(
                            'location_on',
                            size: 18,
                            color: prefs.preferredCampusId == c.id
                                ? tokens.brandPrimary
                                : tokens.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(c.name, style: text.badgeMetadata),
                                Text(
                                  c.subtitle,
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(color: tokens.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          UniBookIcon(
                            prefs.preferredCampusId == c.id
                                ? 'radio_button_checked'
                                : 'radio_button_unchecked',
                            size: 18,
                            color: prefs.preferredCampusId == c.id
                                ? tokens.brandPrimary
                                : tokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Notification Toggles inside Material wrapper
          Material(
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: UniBookRadius.cardBorderRadius,
              side: BorderSide(color: tokens.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Thông báo & Nhắc hẹn', style: text.cardTitle),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('settings_match_alert_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: prefs.matchAlertEnabled,
                    onChanged: (v) => onUpdateToggles(matchAlertEnabled: v),
                    title: Text(
                      'Gợi ý sách môn kỳ tới (Auto-Match)',
                      style: text.badgeMetadata,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('settings_push_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: prefs.pushEnabled,
                    onChanged: (v) => onUpdateToggles(pushEnabled: v),
                    title: Text(
                      'Nhắc lịch hẹn tại trường & Tin nhắn',
                      style: text.badgeMetadata,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('settings_chat_sound_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: prefs.chatSoundEnabled,
                    onChanged: (v) => onUpdateToggles(chatSoundEnabled: v),
                    title: Text(
                      'Âm báo tin nhắn Safe Chat',
                      style: text.badgeMetadata,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          UniBookButton(
            key: const ValueKey<String>('settings_open_security_button'),
            label: 'Bảo mật phiên & Quyền riêng tư (08-05)',
            variant: UniBookButtonVariant.outline,
            leadingIcon: 'lock',
            onPressed: onOpenSecurity,
          ),
          const SizedBox(height: 10),
          UniBookButton(
            key: const ValueKey<String>('settings_open_safety_button'),
            label: 'Trung tâm An toàn & Chặn TK (08-03)',
            variant: UniBookButtonVariant.outline,
            leadingIcon: 'shield',
            onPressed: onOpenSafetyCenter,
          ),
        ],
      ),
    );
  }
}
