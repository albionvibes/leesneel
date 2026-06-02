/// Роль пользователя: атлет (ребёнок) или регулятор (родитель).
enum AppRole {
  athlete,
  regulator,
}

/// Профиль после онбординга. [familyId] обязателен — без связки приложение не работает.
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.role,
    required this.companionId,
    required this.userId,
    required this.familyId,
    this.sportId,
    /// Последний показанный код приглашения (UI), не заменяет [familyId].
    this.lastInviteCode,
    /// Время последнего целевого действия (ISO 8601) для push «24 ч молчания».
    this.lastMeaningfulActionAtIso,
    /// Когда отправлен реактивационный push за текущий период бездействия.
    this.lastSilenceReactivationPushAtIso,
  });

  final String displayName;
  final AppRole role;
  final String companionId;
  final String userId;
  final String familyId;
  final String? sportId;
  final String? lastInviteCode;
  final String? lastMeaningfulActionAtIso;
  final String? lastSilenceReactivationPushAtIso;

  bool get isAthlete => role == AppRole.athlete;
  bool get isRegulator => role == AppRole.regulator;
  bool get isLinkedToFamily => familyId.trim().isNotEmpty;

  String get roleTitle => role == AppRole.athlete ? 'Атлет' : 'Регулятор';

  /// Миграция со старого поля [parentKey].
  static String? _lastInviteFromJson(Map<String, dynamic> json) =>
      json['lastInviteCode'] as String? ?? json['parentKey'] as String?;

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'role': role.name,
        'companionId': companionId,
        'userId': userId,
        'familyId': familyId,
        'sportId': sportId,
        'lastInviteCode': lastInviteCode,
        'lastMeaningfulActionAtIso': lastMeaningfulActionAtIso,
        'lastSilenceReactivationPushAtIso': lastSilenceReactivationPushAtIso,
      };

  static UserProfile? tryFromJson(Map<String, dynamic> json) {
    final familyId = json['familyId'] as String? ?? '';
    final userId = json['userId'] as String? ?? '';
    if (familyId.trim().isEmpty || userId.trim().isEmpty) return null;

    return UserProfile(
      displayName: json['displayName'] as String? ?? '',
      role: AppRole.values.byName((json['role'] as String?) ?? 'athlete'),
      companionId: json['companionId'] as String? ?? 'neil',
      userId: userId,
      familyId: familyId,
      sportId: json['sportId'] as String?,
      lastInviteCode: _lastInviteFromJson(json),
      lastMeaningfulActionAtIso:
          json['lastMeaningfulActionAtIso'] as String?,
      lastSilenceReactivationPushAtIso:
          json['lastSilenceReactivationPushAtIso'] as String?,
    );
  }

  static UserProfile fromJson(Map<String, dynamic> json) {
    final parsed = tryFromJson(json);
    if (parsed == null) {
      throw FormatException(
        'Invalid UserProfile: familyId and userId required',
      );
    }
    return parsed;
  }

  UserProfile copyWith({
    String? displayName,
    AppRole? role,
    String? companionId,
    String? userId,
    String? sportId,
    String? familyId,
    String? lastInviteCode,
    String? lastMeaningfulActionAtIso,
    String? lastSilenceReactivationPushAtIso,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      companionId: companionId ?? this.companionId,
      userId: userId ?? this.userId,
      familyId: familyId ?? this.familyId,
      sportId: sportId ?? this.sportId,
      lastInviteCode: lastInviteCode ?? this.lastInviteCode,
      lastMeaningfulActionAtIso:
          lastMeaningfulActionAtIso ?? this.lastMeaningfulActionAtIso,
      lastSilenceReactivationPushAtIso: lastSilenceReactivationPushAtIso ??
          this.lastSilenceReactivationPushAtIso,
    );
  }

  DateTime? get lastMeaningfulActionAt =>
      _parseIsoDateTime(lastMeaningfulActionAtIso);

  DateTime? get lastSilenceReactivationPushAt =>
      _parseIsoDateTime(lastSilenceReactivationPushAtIso);

  static DateTime? _parseIsoDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }
}
