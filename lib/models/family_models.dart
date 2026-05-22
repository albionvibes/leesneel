/// Кому предназначен код приглашения.
enum InviteTargetRole {
  athlete,
  regulator,
}

/// Запись семьи на устройстве / в облаке.
class FamilyRecord {
  const FamilyRecord({
    required this.id,
    required this.createdAtIso,
    this.regulatorUserId,
    this.regulatorDisplayName,
    this.athleteUserId,
    this.athleteDisplayName,
    this.createdBy = InviteTargetRole.regulator,
    this.storedInviteCode,
    this.pendingInviteTarget,
  });

  final String id;
  final String createdAtIso;
  final String? regulatorUserId;
  final String? regulatorDisplayName;
  final String? athleteUserId;
  final String? athleteDisplayName;

  /// Кто создал семью (ждёт подключения второй роли).
  final InviteTargetRole createdBy;

  /// Актуальный код для второй роли (дубль в семье + в профиле создателя).
  final String? storedInviteCode;

  /// Кому передать код: атлет или регулятор.
  final InviteTargetRole? pendingInviteTarget;

  bool get hasRegulator =>
      regulatorUserId != null && regulatorUserId!.trim().isNotEmpty;

  bool get hasAthlete =>
      athleteUserId != null && athleteUserId!.trim().isNotEmpty;

  bool get isComplete => hasRegulator && hasAthlete;

  FamilyRecord copyWith({
    String? regulatorUserId,
    String? regulatorDisplayName,
    String? athleteUserId,
    String? athleteDisplayName,
    String? storedInviteCode,
    InviteTargetRole? pendingInviteTarget,
  }) {
    return FamilyRecord(
      id: id,
      createdAtIso: createdAtIso,
      regulatorUserId: regulatorUserId ?? this.regulatorUserId,
      regulatorDisplayName: regulatorDisplayName ?? this.regulatorDisplayName,
      athleteUserId: athleteUserId ?? this.athleteUserId,
      athleteDisplayName: athleteDisplayName ?? this.athleteDisplayName,
      createdBy: createdBy,
      storedInviteCode: storedInviteCode ?? this.storedInviteCode,
      pendingInviteTarget: pendingInviteTarget ?? this.pendingInviteTarget,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAtIso': createdAtIso,
        'regulatorUserId': regulatorUserId,
        'regulatorDisplayName': regulatorDisplayName,
        'athleteUserId': athleteUserId,
        'athleteDisplayName': athleteDisplayName,
        'createdBy': createdBy.name,
        'storedInviteCode': storedInviteCode,
        'pendingInviteTarget': pendingInviteTarget?.name,
      };

  static FamilyRecord fromJson(Map<String, dynamic> json) {
    final createdByRaw = json['createdBy'] as String?;
    final createdBy = createdByRaw == 'athlete'
        ? InviteTargetRole.athlete
        : InviteTargetRole.regulator;
    final regulatorId = json['regulatorUserId'] as String?;
    return FamilyRecord(
      id: json['id'] as String? ?? '',
      createdAtIso: json['createdAtIso'] as String? ?? '',
      regulatorUserId:
          regulatorId != null && regulatorId.isEmpty ? null : regulatorId,
      regulatorDisplayName: json['regulatorDisplayName'] as String?,
      athleteUserId: json['athleteUserId'] as String?,
      athleteDisplayName: json['athleteDisplayName'] as String?,
      createdBy: createdBy,
      storedInviteCode: json['storedInviteCode'] as String?,
      pendingInviteTarget: json['pendingInviteTarget'] == 'regulator'
          ? InviteTargetRole.regulator
          : json['pendingInviteTarget'] == 'athlete'
              ? InviteTargetRole.athlete
              : null,
    );
  }
}

/// Приглашение в семью (храним хэш кода, не plaintext).
class FamilyInviteRecord {
  const FamilyInviteRecord({
    required this.codeHash,
    required this.familyId,
    required this.createdAtIso,
    required this.expiresAtIso,
    required this.createdByUserId,
    required this.targetRole,
    this.usedAtIso,
    this.usedByUserId,
  });

  final String codeHash;
  final String familyId;
  final String createdAtIso;
  final String expiresAtIso;
  final String createdByUserId;
  final InviteTargetRole targetRole;
  final String? usedAtIso;
  final String? usedByUserId;

  bool get isUsed => usedAtIso != null;
  /// Ключи не истекают (поле оставлено для совместимости с будущим API).
  bool isExpired(DateTime now) {
    if (expiresAtIso.isEmpty) return false;
    final at = DateTime.tryParse(expiresAtIso);
    if (at == null) return false;
    return at.isBefore(now);
  }

  FamilyInviteRecord markUsed({
    required String usedAtIso,
    required String usedByUserId,
  }) {
    return FamilyInviteRecord(
      codeHash: codeHash,
      familyId: familyId,
      createdAtIso: createdAtIso,
      expiresAtIso: expiresAtIso,
      createdByUserId: createdByUserId,
      targetRole: targetRole,
      usedAtIso: usedAtIso,
      usedByUserId: usedByUserId,
    );
  }

  Map<String, dynamic> toJson() => {
        'codeHash': codeHash,
        'familyId': familyId,
        'createdAtIso': createdAtIso,
        'expiresAtIso': expiresAtIso,
        'createdByUserId': createdByUserId,
        'targetRole': targetRole.name,
        'usedAtIso': usedAtIso,
        'usedByUserId': usedByUserId,
      };

  static FamilyInviteRecord fromJson(Map<String, dynamic> json) {
    final targetRaw = json['targetRole'] as String?;
    final target = targetRaw == 'regulator'
        ? InviteTargetRole.regulator
        : InviteTargetRole.athlete;
    return FamilyInviteRecord(
      codeHash: json['codeHash'] as String? ?? '',
      familyId: json['familyId'] as String? ?? '',
      createdAtIso: json['createdAtIso'] as String? ?? '',
      expiresAtIso: json['expiresAtIso'] as String? ?? '',
      createdByUserId: json['createdByUserId'] as String? ?? '',
      targetRole: target,
      usedAtIso: json['usedAtIso'] as String?,
      usedByUserId: json['usedByUserId'] as String?,
    );
  }
}

enum RedeemInviteFailure {
  invalidFormat,
  notFound,
  expired,
  alreadyUsed,
  familyFull,
  wrongRole,
}

class RedeemInviteResult {
  const RedeemInviteResult._({
    this.familyId,
    this.userId,
    this.failure,
  });

  final String? familyId;
  final String? userId;
  final RedeemInviteFailure? failure;

  bool get ok => familyId != null && userId != null && failure == null;

  factory RedeemInviteResult.success({
    required String familyId,
    required String userId,
  }) =>
      RedeemInviteResult._(familyId: familyId, userId: userId);

  factory RedeemInviteResult.fail(RedeemInviteFailure failure) =>
      RedeemInviteResult._(failure: failure);
}

class CreateFamilyWithInviteResult {
  const CreateFamilyWithInviteResult({
    required this.familyId,
    required this.inviteCode,
    required this.userId,
    required this.inviteTargetRole,
  });

  final String familyId;
  final String inviteCode;
  final String userId;
  final InviteTargetRole inviteTargetRole;
}

/// Сообщения об ошибках привязки для UI.
String redeemFailureMessage(
  RedeemInviteFailure failure, {
  InviteTargetRole? expectedTarget,
}) {
  switch (failure) {
    case RedeemInviteFailure.invalidFormat:
      return 'Неверный формат ключа. Пример: ABCD-EFGH-JKLM';
    case RedeemInviteFailure.notFound:
      return 'Ключ не найден. Проверь, что второй участник уже создал семью '
          'и передал актуальный ключ.';
    case RedeemInviteFailure.expired:
      return 'Срок действия ключа истёк. Попроси создать новый ключ.';
    case RedeemInviteFailure.alreadyUsed:
      return 'Этот ключ уже использован.';
    case RedeemInviteFailure.familyFull:
      if (expectedTarget == InviteTargetRole.athlete) {
        return 'В этой семье уже подключён Атлет.';
      }
      if (expectedTarget == InviteTargetRole.regulator) {
        return 'В этой семье уже подключён Регулятор.';
      }
      return 'В этой семье уже подключён второй участник.';
    case RedeemInviteFailure.wrongRole:
      return 'Этот ключ предназначен для другой роли. '
          'Проверь, что выбрана правильная роль в начале онбординга.';
  }
}
