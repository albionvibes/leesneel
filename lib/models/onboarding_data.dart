import 'user_profile.dart';

/// Данные онбординга между экранами. [familyId] и [userId] обязательны перед финишем.
class OnboardingData {
  const OnboardingData({
    required this.role,
    this.displayName,
    this.companionId,
    this.sportId,
    this.lastInviteCode,
    this.familyId,
    this.userId,
  });

  final AppRole role;
  final String? displayName;
  final String? companionId;
  final String? sportId;
  final String? lastInviteCode;
  final String? familyId;
  final String? userId;

  String get roleTitle => role == AppRole.athlete ? 'Атлет' : 'Регулятор';

  bool get hasFamilyLink =>
      familyId != null &&
      familyId!.trim().isNotEmpty &&
      userId != null &&
      userId!.trim().isNotEmpty;

  OnboardingData copyWith({
    AppRole? role,
    String? displayName,
    String? companionId,
    String? sportId,
    String? lastInviteCode,
    String? familyId,
    String? userId,
  }) {
    return OnboardingData(
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      companionId: companionId ?? this.companionId,
      sportId: sportId ?? this.sportId,
      lastInviteCode: lastInviteCode ?? this.lastInviteCode,
      familyId: familyId ?? this.familyId,
      userId: userId ?? this.userId,
    );
  }

  UserProfile toProfile() {
    if (!hasFamilyLink) {
      throw StateError(
        'Связка семьи обязательна: пройдите шаг с ключом до конца онбординга.',
      );
    }
    return UserProfile(
      displayName: displayName ?? '',
      role: role,
      companionId: companionId ?? 'neil',
      userId: userId!,
      familyId: familyId!,
      sportId: sportId,
      lastInviteCode: lastInviteCode,
    );
  }
}
