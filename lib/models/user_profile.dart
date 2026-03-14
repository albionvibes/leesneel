/// Роль пользователя: атлет (ребёнок) или регулятор (родитель).
enum AppRole {
  /// Ребёнок — выполняет контракты, может запрашивать контракты у родителя.
  athlete,

  /// Родитель — создаёт контракты для ребёнка.
  regulator,
}

/// Профиль пользователя после онбординга (сохраняется локально).
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.role,
    required this.companionId,
    this.sportId,
    this.parentKey,
  });

  final String displayName;
  final AppRole role;
  final String companionId;
  final String? sportId;
  final String? parentKey;

  bool get isAthlete => role == AppRole.athlete;
  bool get isRegulator => role == AppRole.regulator;

  String get roleTitle => role == AppRole.athlete ? 'Атлет' : 'Регулятор';

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'role': role.name,
        'companionId': companionId,
        'sportId': sportId,
        'parentKey': parentKey,
      };

  static UserProfile fromJson(Map<String, dynamic> json) {
    return UserProfile(
      displayName: json['displayName'] as String? ?? '',
      role: AppRole.values.byName((json['role'] as String?) ?? 'athlete'),
      companionId: json['companionId'] as String? ?? 'neil',
      sportId: json['sportId'] as String?,
      parentKey: json['parentKey'] as String?,
    );
  }
}
