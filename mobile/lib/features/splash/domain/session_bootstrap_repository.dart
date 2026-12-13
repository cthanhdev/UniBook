import 'package:flutter/foundation.dart';

/// Represents the resolved startup routing state for UniBook (`FLOW-01`).
enum SessionStartupState {
  /// First launch or unauthenticated user who has not entered guest mode.
  firstLaunch,

  /// User has an active authenticated session.
  authenticated,

  /// User chose to browse textbooks in read-only guest preview (`02-01`).
  guestReadOnly,
}

/// Immutable snapshot of session bootstrap, onboarding, verification,
/// notification permission, and active campus state.
@immutable
class SessionBootstrapStatus {
  /// Creates a [SessionBootstrapStatus].
  const SessionBootstrapStatus({
    this.startupState = SessionStartupState.firstLaunch,
    this.hasCompletedOnboarding = false,
    this.isVerifiedStudent = false,
    this.isIdCardPending24h = false,
    this.notificationPermissionGranted = false,
    this.campusName,
  });

  /// Current startup routing state (`firstLaunch`, `authenticated`, `guestReadOnly`).
  final SessionStartupState startupState;

  /// Whether the user has completed or skipped the 3-step onboarding (`01-03`..`01-05`).
  final bool hasCompletedOnboarding;

  /// Whether the student identity has been verified (`Verified Student`).
  final bool isVerifiedStudent;

  /// Whether backup Student ID Card KYC is pending moderator review (`02-10`).
  final bool isIdCardPending24h;

  /// Whether OS push notification permission has been granted.
  final bool notificationPermissionGranted;

  /// Optional active campus display name (e.g., `Cơ sở 1 — Lý Thường Kiệt`).
  final String? campusName;

  /// Returns a copy of this status with the given fields replaced.
  SessionBootstrapStatus copyWith({
    SessionStartupState? startupState,
    bool? hasCompletedOnboarding,
    bool? isVerifiedStudent,
    bool? isIdCardPending24h,
    bool? notificationPermissionGranted,
    String? campusName,
    bool clearCampusName = false,
  }) {
    return SessionBootstrapStatus(
      startupState: startupState ?? this.startupState,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isVerifiedStudent: isVerifiedStudent ?? this.isVerifiedStudent,
      isIdCardPending24h: isIdCardPending24h ?? this.isIdCardPending24h,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      campusName: clearCampusName ? null : (campusName ?? this.campusName),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionBootstrapStatus &&
        other.startupState == startupState &&
        other.hasCompletedOnboarding == hasCompletedOnboarding &&
        other.isVerifiedStudent == isVerifiedStudent &&
        other.isIdCardPending24h == isIdCardPending24h &&
        other.notificationPermissionGranted == notificationPermissionGranted &&
        other.campusName == campusName;
  }

  @override
  int get hashCode => Object.hash(
        startupState,
        hasCompletedOnboarding,
        isVerifiedStudent,
        isIdCardPending24h,
        notificationPermissionGranted,
        campusName,
      );

  @override
  String toString() {
    return 'SessionBootstrapStatus('
        'startupState: $startupState, '
        'hasCompletedOnboarding: $hasCompletedOnboarding, '
        'isVerifiedStudent: $isVerifiedStudent, '
        'notificationPermissionGranted: $notificationPermissionGranted, '
        'campusName: $campusName'
        ')';
  }
}

/// Platform-agnostic OS boundary for querying and requesting notification
/// permission, keeping Android/iOS specifics out of domain and UI (ADR-0001).
abstract interface class NotificationPermissionAdapter {
  /// Prompts the user for OS notification permission and returns whether granted.
  Future<bool> requestPermission();

  /// Checks whether OS notification permission is currently granted.
  Future<bool> hasPermission();
}

/// Repository boundary for Cluster 1 session bootstrap, onboarding completion,
/// guest read-only preview, and notification preference syncing (`M-APP-01`).
abstract interface class SessionBootstrapRepository {
  /// Resolves the startup session and preference flags (`GET /api/v1/auth/me`).
  Future<SessionBootstrapStatus> checkSession();

  /// Marks the 3-step onboarding flow as completed (`PATCH /api/v1/students/me/preferences`).
  Future<void> completeOnboarding();

  /// Transitions the session into read-only guest preview (`02-01` -> `03-01`).
  Future<void> enterGuestReadOnly();

  /// Requests OS notification permission and persists the preference.
  Future<bool> requestNotifications();

  /// Signs out the current account (`POST /api/v1/auth/logout`) and clears
  /// local credentials (`AUD-07`).
  Future<void> signOut();

  /// Overrides the startup state in-memory for QA/dev verification.
  void setDebugStartupState(SessionStartupState state);
}
