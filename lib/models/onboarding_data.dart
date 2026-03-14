import 'user_profile.dart';

/// Данные, собираемые по ходу онбординга (передаются между экранами).
class OnboardingData {
  const OnboardingData({
    required this.role,
    this.displayName,
    this.companionId,
    this.sportId,
    this.parentKey,
  });

  final AppRole role;
  final String? displayName;
  final String? companionId;
  final String? sportId;
  final String? parentKey;

  String get roleTitle => role == AppRole.athlete ? 'Атлет' : 'Регулятор';

  OnboardingData copyWith({
    AppRole? role,
    String? displayName,
    String? companionId,
    String? sportId,
    String? parentKey,
  }) {
    return OnboardingData(
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      companionId: companionId ?? this.companionId,
      sportId: sportId ?? this.sportId,
      parentKey: parentKey ?? this.parentKey,
    );
  }

  UserProfile toProfile() {
    return UserProfile(
      displayName: displayName ?? '',
      role: role,
      companionId: companionId ?? 'neil',
      sportId: sportId,
      parentKey: parentKey,
    );
  }
}
