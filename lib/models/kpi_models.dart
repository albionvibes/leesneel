/// Модели данных модуля «KPI-Дневник».
///
/// Хранятся в [SafeDashboardData]. Изолированный стрик — не влияет на PRO-рейтинг.

// ─── Enums ──────────────────────────────────────────────────────────────────

enum KpiGoalStatus { active, archived }

enum KpiGoalChangeStatus { pending, accepted, rejected }

// ─── Шаблон предустановленного навыка ────────────────────────────────────────

/// Лёгкий объект для списка выбора навыка при настройке (без id/athleteId).
class KpiSkillTemplate {
  const KpiSkillTemplate({
    required this.name,
    required this.unit,
    this.isDescending = false,
  });

  final String name;
  final String unit;

  /// true = меньше лучше (время, ошибки).
  final bool isDescending;
}

// ─── KpiSkill ────────────────────────────────────────────────────────────────

class KpiSkill {
  const KpiSkill({
    required this.id,
    required this.name,
    required this.unit,
    this.isDescending = false,
    this.isCustom = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String unit;
  final bool isDescending;
  final bool isCustom;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'isDescending': isDescending,
    'isCustom': isCustom,
    'createdAt': createdAt.toIso8601String(),
  };

  static KpiSkill fromJson(Map<String, dynamic> json) => KpiSkill(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    unit: json['unit'] as String? ?? 'шт.',
    isDescending: json['isDescending'] as bool? ?? false,
    isCustom: json['isCustom'] as bool? ?? false,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now(),
  );
}

// ─── KpiGoal ─────────────────────────────────────────────────────────────────

class KpiGoal {
  const KpiGoal({
    required this.id,
    required this.skillId,
    required this.targetValue,
    this.streakLength = 3,
    required this.streakRewardNc,
    this.status = KpiGoalStatus.active,
    required this.createdAt,
  });

  final String id;
  final String skillId;
  final double targetValue;

  /// Сколько тренировок подряд с достигнутой целью = награда (2–10, дефолт 3).
  final int streakLength;

  final int streakRewardNc;
  final KpiGoalStatus status;
  final DateTime createdAt;

  bool get isActive => status == KpiGoalStatus.active;

  KpiGoal copyWith({
    KpiGoalStatus? status,
    double? targetValue,
    int? streakLength,
    int? streakRewardNc,
  }) =>
      KpiGoal(
        id: id,
        skillId: skillId,
        targetValue: targetValue ?? this.targetValue,
        streakLength: streakLength ?? this.streakLength,
        streakRewardNc: streakRewardNc ?? this.streakRewardNc,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'skillId': skillId,
    'targetValue': targetValue,
    'streakLength': streakLength,
    'streakRewardNc': streakRewardNc,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  static KpiGoal fromJson(Map<String, dynamic> json) => KpiGoal(
    id: json['id'] as String? ?? '',
    skillId: json['skillId'] as String? ?? '',
    targetValue: (json['targetValue'] as num?)?.toDouble() ?? 0,
    streakLength: (json['streakLength'] as num?)?.toInt() ?? 3,
    streakRewardNc: (json['streakRewardNc'] as num?)?.toInt() ?? 0,
    status: KpiGoalStatus.values.firstWhere(
      (s) => s.name == (json['status'] as String?),
      orElse: () => KpiGoalStatus.active,
    ),
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now(),
  );
}

// ─── KpiEntry ────────────────────────────────────────────────────────────────

class KpiEntry {
  const KpiEntry({
    required this.id,
    required this.skillId,
    this.contributionId,
    required this.value,
    required this.achievedGoal,
    this.parentComment,
    required this.createdAt,
  });

  final String id;
  final String skillId;
  final String? contributionId;
  final double value;
  final bool achievedGoal;
  final String? parentComment;
  final DateTime createdAt;

  KpiEntry copyWith({String? parentComment}) => KpiEntry(
    id: id,
    skillId: skillId,
    contributionId: contributionId,
    value: value,
    achievedGoal: achievedGoal,
    parentComment: parentComment ?? this.parentComment,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'skillId': skillId,
    'contributionId': contributionId,
    'value': value,
    'achievedGoal': achievedGoal,
    'parentComment': parentComment,
    'createdAt': createdAt.toIso8601String(),
  };

  static KpiEntry fromJson(Map<String, dynamic> json) => KpiEntry(
    id: json['id'] as String? ?? '',
    skillId: json['skillId'] as String? ?? '',
    contributionId: json['contributionId'] as String?,
    value: (json['value'] as num?)?.toDouble() ?? 0,
    achievedGoal: json['achievedGoal'] as bool? ?? false,
    parentComment: json['parentComment'] as String?,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now(),
  );
}

// ─── KpiStreak ───────────────────────────────────────────────────────────────

class KpiStreak {
  const KpiStreak({
    required this.skillId,
    this.currentCount = 0,
    required this.lastUpdatedAt,
  });

  final String skillId;

  /// Количество тренировок подряд с достигнутой целью.
  final int currentCount;

  final DateTime lastUpdatedAt;

  KpiStreak copyWith({int? currentCount, DateTime? lastUpdatedAt}) => KpiStreak(
    skillId: skillId,
    currentCount: currentCount ?? this.currentCount,
    lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
  );

  Map<String, dynamic> toJson() => {
    'skillId': skillId,
    'currentCount': currentCount,
    'lastUpdatedAt': lastUpdatedAt.toIso8601String(),
  };

  static KpiStreak fromJson(Map<String, dynamic> json) => KpiStreak(
    skillId: json['skillId'] as String? ?? '',
    currentCount: (json['currentCount'] as num?)?.toInt() ?? 0,
    lastUpdatedAt: DateTime.tryParse(json['lastUpdatedAt'] as String? ?? '') ??
        DateTime.now(),
  );
}

// ─── KpiGoalChangeRequest ────────────────────────────────────────────────────

class KpiGoalChangeRequest {
  const KpiGoalChangeRequest({
    required this.id,
    required this.skillId,
    required this.proposedBy,
    required this.oldTargetValue,
    required this.newTargetValue,
    this.status = KpiGoalChangeStatus.pending,
    required this.createdAt,
  });

  final String id;
  final String skillId;

  /// Кто инициировал: 'athlete' | 'regulator'.
  final String proposedBy;

  final double oldTargetValue;
  final double newTargetValue;
  final KpiGoalChangeStatus status;
  final DateTime createdAt;

  bool get isPending => status == KpiGoalChangeStatus.pending;

  KpiGoalChangeRequest copyWith({KpiGoalChangeStatus? status}) =>
      KpiGoalChangeRequest(
        id: id,
        skillId: skillId,
        proposedBy: proposedBy,
        oldTargetValue: oldTargetValue,
        newTargetValue: newTargetValue,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'skillId': skillId,
    'proposedBy': proposedBy,
    'oldTargetValue': oldTargetValue,
    'newTargetValue': newTargetValue,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  static KpiGoalChangeRequest fromJson(Map<String, dynamic> json) =>
      KpiGoalChangeRequest(
        id: json['id'] as String? ?? '',
        skillId: json['skillId'] as String? ?? '',
        proposedBy: json['proposedBy'] as String? ?? 'regulator',
        oldTargetValue: (json['oldTargetValue'] as num?)?.toDouble() ?? 0,
        newTargetValue: (json['newTargetValue'] as num?)?.toDouble() ?? 0,
        status: KpiGoalChangeStatus.values.firstWhere(
          (s) => s.name == (json['status'] as String?),
          orElse: () => KpiGoalChangeStatus.pending,
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
