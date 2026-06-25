import '../data/deposit_categories.dart';
import 'kpi_models.dart';

/// Событие в «графике вкладов» (расписание).
class SafeScheduleEvent {
  const SafeScheduleEvent({
    required this.dayIndices,
    required this.categoryId,
    required this.subcategoryTitle,
    required this.hour,
    required this.minute,
    required this.rewardMH,
  });

  /// Индексы дней недели: 0=Пн ... 6=Вс.
  final List<int> dayIndices;
  final String categoryId;
  final String subcategoryTitle;
  final int hour;
  final int minute;
  final int rewardMH;

  Map<String, dynamic> toJson() => {
    'dayIndices': dayIndices,
    'categoryId': categoryId,
    'subcategoryTitle': subcategoryTitle,
    'hour': hour,
    'minute': minute,
    'rewardMH': rewardMH,
  };

  static SafeScheduleEvent fromJson(Map<String, dynamic> json) {
    final rawDays = json['dayIndices'] as List<dynamic>?;
    final days = rawDays != null
        ? rawDays
              .map((e) => (e as num).toInt())
              .where((d) => d >= 0 && d <= 6)
              .toList()
        : <int>[];
    return SafeScheduleEvent(
      dayIndices: days,
      categoryId: json['categoryId'] as String? ?? '',
      subcategoryTitle: json['subcategoryTitle'] as String? ?? '',
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      rewardMH: (json['rewardMH'] as num?)?.toInt() ?? 0,
    );
  }

  /// Стабильный ключ слота «событие + день недели» (статус фото для регулятора).
  String scheduleSlotKey(int dayIndex) {
    return '$categoryId\x1f$subcategoryTitle\x1f$hour\x1f$minute\x1f$rewardMH\x1f$dayIndex';
  }

  /// Одинаковые часы:минуты и пересечение по дню недели.
  bool sharesTimeSlotWith(SafeScheduleEvent other) {
    if (hour != other.hour || minute != other.minute) return false;
    for (final d in dayIndices) {
      if (other.dayIndices.contains(d)) return true;
    }
    return false;
  }

  /// Два события на одно и то же время в один день.
  static bool listHasTimeConflict(Iterable<SafeScheduleEvent> events) {
    final list = events.toList();
    for (var i = 0; i < list.length; i++) {
      for (var j = i + 1; j < list.length; j++) {
        if (list[i].sharesTimeSlotWith(list[j])) return true;
      }
    }
    return false;
  }
}

/// Данные дашборда вкладки «Сейф» (реальные, не мок).
class SafeDashboardData {
  const SafeDashboardData({
    this.balanceNc = 0,
    this.streakDays = 0,
    this.proPercent = 0.0,
    this.lastApprovedContributionDateIso,
    this.lastTwoDayMissPenaltyAnchorDateIso,
    this.contributionCostConfigured = false,
    this.scheduleConfigured = false,
    this.contractsCount = 0,
    this.pendingDepositsCount = 0,
    this.smartContracts = const [],
    this.pendingContractRequests = const [],
    this.depositCategories = const [],
    this.scheduleEvents = const [],
    this.scheduleSlotPhotoUploadedKeys = const [],
    Map<String, String>? scheduleSlotProofPhotoPaths,
    this.auditHistory = const [],
    this.dailySummaryHistory = const [],
    this.lastDailySummarySentForDateIso,
    this.regulatorAuditNotifiedKeys = const [],
    this.athleteApprovalNotifiedKeys = const [],
    this.athleteRejectionNotifiedKeys = const [],
    this.lastStreakRiskPushAnchorIso,
    this.regulatorAuditOverdueNotifiedKeys = const [],
    this.regulatorContractRequestNotifiedKeys = const [],
    this.athleteContractRequestRejectedNotifiedKeys = const [],
    this.athleteContractActivatedNotifiedKeys = const [],
    this.athleteProThresholdNotifiedKeys = const [],
    this.lastMarketGoalActionAtIso,
    this.lastMarketGoalReminderAnchorIso,
    this.attentionConfig,
    this.attentionEntries = const [],
    this.attentionStreakNotifiedKeys = const [],
    this.kpiSkills = const [],
    this.kpiGoals = const [],
    this.kpiEntries = const [],
    this.kpiStreaks = const [],
    this.kpiGoalChangeRequests = const [],
    Map<String, int>? kpiSkipCounters,
    this.kpiStreakRewardNotifiedKeys = const [],
  }) : _scheduleSlotProofPhotoPaths = scheduleSlotProofPhotoPaths,
       _kpiSkipCounters = kpiSkipCounters;

  /// Баланс в Монетах Нила (NC).
  final int balanceNc;

  /// Подряд дней с вкладами (серия).
  final int streakDays;

  /// Прогресс PRO (0.0..1.0), отображается как процент.
  final double proPercent;

  /// Локальная дата (yyyy-mm-dd), когда был последний одобренный вклад.
  final String? lastApprovedContributionDateIso;

  /// Последний пропущенный календарный день (yyyy-mm-dd), за который уже списан −1% PRO.
  final String? lastTwoDayMissPenaltyAnchorDateIso;

  /// Настроена ли стоимость вкладов (убрать бейдж «Нужно»).
  final bool contributionCostConfigured;

  /// Есть сохранённые категории или явно отмечена настройка (в т.ч. после миграции данных).
  bool get hasContributionCostSetup =>
      contributionCostConfigured || depositCategories.isNotEmpty;

  /// Настроен ли график (убрать бейдж «Нужно»).
  final bool scheduleConfigured;

  /// Количество контрактов в конструкторе.
  final int contractsCount;

  /// Количество вкладов на проверке.
  final int pendingDepositsCount;

  /// Список смарт-контрактов (целей) для отображения в блоке внизу.
  final List<SmartContractGoal> smartContracts;

  /// Запросы на создание контракта, отправленные атлетом регулятору.
  final List<ContractRequestItem> pendingContractRequests;

  /// Сохранённые категории и стоимость вкладов (для родителя и ребёнка).
  final List<DepositCategory> depositCategories;

  /// Сохранённый график вкладов (события расписания).
  final List<SafeScheduleEvent> scheduleEvents;

  /// Ключи слотов [SafeScheduleEvent.scheduleSlotKey], по которым атлет отправил фото на проверку.
  final List<String> scheduleSlotPhotoUploadedKeys;

  /// Локальные пути к копиям фото (nullable storage: после hot reload / битого JSON не падаем).
  final Map<String, String>? _scheduleSlotProofPhotoPaths;

  /// Локальные пути к копиям фото подтверждения по ключу слота (только пока слот в очереди аудита).
  Map<String, String> get scheduleSlotProofPhotoPaths =>
      _scheduleSlotProofPhotoPaths ?? const {};

  /// История решений аудита по слотам (подтверждено/отклонено).
  final List<AuditHistoryEntry> auditHistory;

  /// История отправленных утренних push-отчётов (для графиков продуктивности).
  final List<DailySummaryPushEntry> dailySummaryHistory;

  /// Дата (yyyy-mm-dd), за которую уже отправлен/зафиксирован утренний отчёт.
  final String? lastDailySummarySentForDateIso;

  /// Ключи слотов аудита, о которых регулятору уже отправлен push «нужно решение».
  final List<String> regulatorAuditNotifiedKeys;

  /// Ключи (decidedAtIso) одобренных вкладов, о которых атлету уже отправлен push об успехе.
  final List<String> athleteApprovalNotifiedKeys;

  /// Ключи (decidedAtIso) отклонённых вкладов, о которых атлету уже отправлен push о доработке.
  final List<String> athleteRejectionNotifiedKeys;

  /// Якорь ([lastApprovedContributionDateIso]) периода простоя, за который уже
  /// отправлен push «риск потери стрика» (один push на период бездействия).
  final String? lastStreakRiskPushAnchorIso;

  /// Ключи слотов аудита, по которым регулятору уже отправлен reminder «висит > 12 ч».
  final List<String> regulatorAuditOverdueNotifiedKeys;

  /// Ключи (requestedAtIso) запросов контрактов, о которых регулятору уже отправлен push.
  final List<String> regulatorContractRequestNotifiedKeys;

  /// Ключи (rejectedAtIso) отклонённых запросов контрактов, о которых атлету уже отправлен push.
  final List<String> athleteContractRequestRejectedNotifiedKeys;

  /// Ключи активных контрактов на рынке, о которых атлету уже отправлен push.
  final List<String> athleteContractActivatedNotifiedKeys;

  /// Пороги PRO (80, 90), о которых атлету уже отправлен milestone-push.
  final List<String> athleteProThresholdNotifiedKeys;

  /// Время последнего действия чемпиона на рынке/с целями (ISO 8601).
  final String? lastMarketGoalActionAtIso;

  /// Якорь ([lastMarketGoalActionAtIso]) периода без действий на рынке, за который
  /// уже отправлено «тихое напоминание».
  final String? lastMarketGoalReminderAnchorIso;

  /// Настройки модуля «Детектор транзакций» (null — модуль не активирован).
  final AttentionConfig? attentionConfig;

  /// История заполненных форм Детектора (новые записи первыми).
  final List<AttentionEntry> attentionEntries;

  /// Ключи завершённых стриков, по которым уже отправлен бонусный push.
  final List<String> attentionStreakNotifiedKeys;

  // ─── KPI-Дневник ─────────────────────────────────────────────────────────

  /// Навыки KPI-Дневника (максимум 2 активных).
  final List<KpiSkill> kpiSkills;

  /// Цели KPI (active + archived).
  final List<KpiGoal> kpiGoals;

  /// Записи атлета после тренировок.
  final List<KpiEntry> kpiEntries;

  /// Изолированные стрики по каждому навыку.
  final List<KpiStreak> kpiStreaks;

  /// Запросы на смену цели (история).
  final List<KpiGoalChangeRequest> kpiGoalChangeRequests;

  final Map<String, int>? _kpiSkipCounters;

  /// Счётчики пропусков по skillId (сбрасывается при следующей записи).
  Map<String, int> get kpiSkipCounters => _kpiSkipCounters ?? const {};

  /// Ключи завершённых стриков KPI: '${skillId}_${completedAtIso}'.
  final List<String> kpiStreakRewardNotifiedKeys;

  static const Object _unset = Object();

  SafeDashboardData copyWith({
    int? balanceNc,
    int? streakDays,
    double? proPercent,
    Object? lastApprovedContributionDateIso = _unset,
    Object? lastTwoDayMissPenaltyAnchorDateIso = _unset,
    bool? contributionCostConfigured,
    bool? scheduleConfigured,
    int? contractsCount,
    int? pendingDepositsCount,
    List<SmartContractGoal>? smartContracts,
    List<ContractRequestItem>? pendingContractRequests,
    List<DepositCategory>? depositCategories,
    List<SafeScheduleEvent>? scheduleEvents,
    List<String>? scheduleSlotPhotoUploadedKeys,
    Map<String, String>? scheduleSlotProofPhotoPaths,
    List<AuditHistoryEntry>? auditHistory,
    List<DailySummaryPushEntry>? dailySummaryHistory,
    Object? lastDailySummarySentForDateIso = _unset,
    List<String>? regulatorAuditNotifiedKeys,
    List<String>? athleteApprovalNotifiedKeys,
    List<String>? athleteRejectionNotifiedKeys,
    Object? lastStreakRiskPushAnchorIso = _unset,
    List<String>? regulatorAuditOverdueNotifiedKeys,
    List<String>? regulatorContractRequestNotifiedKeys,
    List<String>? athleteContractRequestRejectedNotifiedKeys,
    List<String>? athleteContractActivatedNotifiedKeys,
    List<String>? athleteProThresholdNotifiedKeys,
    Object? lastMarketGoalActionAtIso = _unset,
    Object? lastMarketGoalReminderAnchorIso = _unset,
    Object? attentionConfig = _unset,
    List<AttentionEntry>? attentionEntries,
    List<String>? attentionStreakNotifiedKeys,
    List<KpiSkill>? kpiSkills,
    List<KpiGoal>? kpiGoals,
    List<KpiEntry>? kpiEntries,
    List<KpiStreak>? kpiStreaks,
    List<KpiGoalChangeRequest>? kpiGoalChangeRequests,
    Map<String, int>? kpiSkipCounters,
    List<String>? kpiStreakRewardNotifiedKeys,
  }) {
    return SafeDashboardData(
      balanceNc: balanceNc ?? this.balanceNc,
      streakDays: streakDays ?? this.streakDays,
      proPercent: proPercent ?? this.proPercent,
      lastApprovedContributionDateIso: identical(
            lastApprovedContributionDateIso,
            _unset,
          )
          ? this.lastApprovedContributionDateIso
          : lastApprovedContributionDateIso as String?,
      lastTwoDayMissPenaltyAnchorDateIso: identical(
            lastTwoDayMissPenaltyAnchorDateIso,
            _unset,
          )
          ? this.lastTwoDayMissPenaltyAnchorDateIso
          : lastTwoDayMissPenaltyAnchorDateIso as String?,
      contributionCostConfigured:
          contributionCostConfigured ?? this.contributionCostConfigured,
      scheduleConfigured: scheduleConfigured ?? this.scheduleConfigured,
      contractsCount: contractsCount ?? this.contractsCount,
      pendingDepositsCount: pendingDepositsCount ?? this.pendingDepositsCount,
      smartContracts: smartContracts ?? this.smartContracts,
      pendingContractRequests:
          pendingContractRequests ?? this.pendingContractRequests,
      depositCategories: depositCategories ?? this.depositCategories,
      scheduleEvents: scheduleEvents ?? this.scheduleEvents,
      scheduleSlotPhotoUploadedKeys:
          scheduleSlotPhotoUploadedKeys ?? this.scheduleSlotPhotoUploadedKeys,
      scheduleSlotProofPhotoPaths:
          scheduleSlotProofPhotoPaths ?? _scheduleSlotProofPhotoPaths,
      auditHistory: auditHistory ?? this.auditHistory,
      dailySummaryHistory: dailySummaryHistory ?? this.dailySummaryHistory,
      lastDailySummarySentForDateIso: identical(
            lastDailySummarySentForDateIso,
            _unset,
          )
          ? this.lastDailySummarySentForDateIso
          : lastDailySummarySentForDateIso as String?,
      regulatorAuditNotifiedKeys:
          regulatorAuditNotifiedKeys ?? this.regulatorAuditNotifiedKeys,
      athleteApprovalNotifiedKeys:
          athleteApprovalNotifiedKeys ?? this.athleteApprovalNotifiedKeys,
      athleteRejectionNotifiedKeys:
          athleteRejectionNotifiedKeys ?? this.athleteRejectionNotifiedKeys,
      lastStreakRiskPushAnchorIso:
          identical(lastStreakRiskPushAnchorIso, _unset)
          ? this.lastStreakRiskPushAnchorIso
          : lastStreakRiskPushAnchorIso as String?,
      regulatorAuditOverdueNotifiedKeys: regulatorAuditOverdueNotifiedKeys ??
          this.regulatorAuditOverdueNotifiedKeys,
      regulatorContractRequestNotifiedKeys:
          regulatorContractRequestNotifiedKeys ??
              this.regulatorContractRequestNotifiedKeys,
      athleteContractRequestRejectedNotifiedKeys:
          athleteContractRequestRejectedNotifiedKeys ??
              this.athleteContractRequestRejectedNotifiedKeys,
      athleteContractActivatedNotifiedKeys:
          athleteContractActivatedNotifiedKeys ??
              this.athleteContractActivatedNotifiedKeys,
      athleteProThresholdNotifiedKeys:
          athleteProThresholdNotifiedKeys ?? this.athleteProThresholdNotifiedKeys,
      lastMarketGoalActionAtIso: identical(lastMarketGoalActionAtIso, _unset)
          ? this.lastMarketGoalActionAtIso
          : lastMarketGoalActionAtIso as String?,
      lastMarketGoalReminderAnchorIso:
          identical(lastMarketGoalReminderAnchorIso, _unset)
          ? this.lastMarketGoalReminderAnchorIso
          : lastMarketGoalReminderAnchorIso as String?,
      attentionConfig: identical(attentionConfig, _unset)
          ? this.attentionConfig
          : attentionConfig as AttentionConfig?,
      attentionEntries: attentionEntries ?? this.attentionEntries,
      attentionStreakNotifiedKeys:
          attentionStreakNotifiedKeys ?? this.attentionStreakNotifiedKeys,
      kpiSkills: kpiSkills ?? this.kpiSkills,
      kpiGoals: kpiGoals ?? this.kpiGoals,
      kpiEntries: kpiEntries ?? this.kpiEntries,
      kpiStreaks: kpiStreaks ?? this.kpiStreaks,
      kpiGoalChangeRequests:
          kpiGoalChangeRequests ?? this.kpiGoalChangeRequests,
      kpiSkipCounters: kpiSkipCounters ?? _kpiSkipCounters,
      kpiStreakRewardNotifiedKeys:
          kpiStreakRewardNotifiedKeys ?? this.kpiStreakRewardNotifiedKeys,
    );
  }

  Map<String, dynamic> toJson() => {
    'balanceNc': balanceNc,
    'streakDays': streakDays,
    'proPercent': proPercent,
    'lastApprovedContributionDateIso': lastApprovedContributionDateIso,
    'lastTwoDayMissPenaltyAnchorDateIso': lastTwoDayMissPenaltyAnchorDateIso,
    'contributionCostConfigured': contributionCostConfigured,
    'scheduleConfigured': scheduleConfigured,
    'contractsCount': contractsCount,
    'pendingDepositsCount': pendingDepositsCount,
    'smartContracts': smartContracts.map((e) => e.toJson()).toList(),
    'pendingContractRequests': pendingContractRequests
        .map((e) => e.toJson())
        .toList(),
    'depositCategories': depositCategories.map((e) => e.toJson()).toList(),
    'scheduleEvents': scheduleEvents.map((e) => e.toJson()).toList(),
    'scheduleSlotPhotoUploadedKeys': scheduleSlotPhotoUploadedKeys,
    'scheduleSlotProofPhotoPaths':
        _scheduleSlotProofPhotoPaths ?? const <String, String>{},
    'auditHistory': auditHistory.map((e) => e.toJson()).toList(),
    'dailySummaryHistory':
        dailySummaryHistory.map((e) => e.toJson()).toList(),
    'lastDailySummarySentForDateIso': lastDailySummarySentForDateIso,
    'regulatorAuditNotifiedKeys': regulatorAuditNotifiedKeys,
    'athleteApprovalNotifiedKeys': athleteApprovalNotifiedKeys,
    'athleteRejectionNotifiedKeys': athleteRejectionNotifiedKeys,
    'lastStreakRiskPushAnchorIso': lastStreakRiskPushAnchorIso,
    'regulatorAuditOverdueNotifiedKeys': regulatorAuditOverdueNotifiedKeys,
    'regulatorContractRequestNotifiedKeys':
        regulatorContractRequestNotifiedKeys,
    'athleteContractRequestRejectedNotifiedKeys':
        athleteContractRequestRejectedNotifiedKeys,
    'athleteContractActivatedNotifiedKeys': athleteContractActivatedNotifiedKeys,
    'athleteProThresholdNotifiedKeys': athleteProThresholdNotifiedKeys,
    'lastMarketGoalActionAtIso': lastMarketGoalActionAtIso,
    'lastMarketGoalReminderAnchorIso': lastMarketGoalReminderAnchorIso,
    'attentionConfig': attentionConfig?.toJson(),
    'attentionEntries': attentionEntries.map((e) => e.toJson()).toList(),
    'attentionStreakNotifiedKeys': attentionStreakNotifiedKeys,
    'kpiSkills': kpiSkills.map((e) => e.toJson()).toList(),
    'kpiGoals': kpiGoals.map((e) => e.toJson()).toList(),
    'kpiEntries': kpiEntries.map((e) => e.toJson()).toList(),
    'kpiStreaks': kpiStreaks.map((e) => e.toJson()).toList(),
    'kpiGoalChangeRequests':
        kpiGoalChangeRequests.map((e) => e.toJson()).toList(),
    'kpiSkipCounters': _kpiSkipCounters ?? const <String, int>{},
    'kpiStreakRewardNotifiedKeys': kpiStreakRewardNotifiedKeys,
  };

  static SafeDashboardData fromJson(Map<String, dynamic> json) {
    final list = json['smartContracts'] as List<dynamic>?;
    final pendingRequestList =
        json['pendingContractRequests'] as List<dynamic>?;
    final catList = json['depositCategories'] as List<dynamic>?;
    final scheduleList = json['scheduleEvents'] as List<dynamic>?;
    final photoKeys = json['scheduleSlotPhotoUploadedKeys'] as List<dynamic>?;
    final auditHistoryList = json['auditHistory'] as List<dynamic>?;
    final dailySummaryList = json['dailySummaryHistory'] as List<dynamic>?;

    // Миграция: старые саммари хранились в auditHistory (kind == dailySummary).
    final migratedSummaries = <DailySummaryPushEntry>[];
    if (auditHistoryList != null) {
      for (final e in auditHistoryList) {
        final map = Map<String, dynamic>.from(e as Map);
        if (map['kind'] == 'dailySummary') {
          migratedSummaries.add(DailySummaryPushEntry.fromLegacyAudit(map));
        }
      }
    }

    return SafeDashboardData(
      balanceNc: json['balanceNc'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      proPercent: (json['proPercent'] as num?)?.toDouble() ?? 0.0,
      lastApprovedContributionDateIso:
          json['lastApprovedContributionDateIso'] as String?,
      lastTwoDayMissPenaltyAnchorDateIso:
          json['lastTwoDayMissPenaltyAnchorDateIso'] as String?,
      contributionCostConfigured:
          json['contributionCostConfigured'] as bool? ?? false,
      scheduleConfigured: json['scheduleConfigured'] as bool? ?? false,
      contractsCount: json['contractsCount'] as int? ?? 0,
      pendingDepositsCount: json['pendingDepositsCount'] as int? ?? 0,
      smartContracts: list != null
          ? list
                .map(
                  (e) => SmartContractGoal.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
      pendingContractRequests: pendingRequestList != null
          ? pendingRequestList
                .map(
                  (e) => ContractRequestItem.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
      depositCategories: catList != null
          ? catList
                .map(
                  (e) => DepositCategory.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
      scheduleEvents: scheduleList != null
          ? scheduleList
                .map(
                  (e) => SafeScheduleEvent.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
      scheduleSlotPhotoUploadedKeys: photoKeys != null
          ? photoKeys.map((e) => e.toString()).toList()
          : [],
      scheduleSlotProofPhotoPaths:
          _decodeScheduleSlotProofPhotoPaths(json['scheduleSlotProofPhotoPaths']),
      auditHistory: auditHistoryList != null
          ? auditHistoryList
                .map((e) => Map<String, dynamic>.from(e as Map))
                .where((map) => map['kind'] != 'dailySummary')
                .map(AuditHistoryEntry.fromJson)
                .toList()
          : [],
      dailySummaryHistory: dailySummaryList != null
          ? dailySummaryList
                .map(
                  (e) => DailySummaryPushEntry.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : migratedSummaries,
      lastDailySummarySentForDateIso:
          json['lastDailySummarySentForDateIso'] as String?,
      regulatorAuditNotifiedKeys:
          (json['regulatorAuditNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      athleteApprovalNotifiedKeys:
          (json['athleteApprovalNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      athleteRejectionNotifiedKeys:
          (json['athleteRejectionNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      lastStreakRiskPushAnchorIso:
          json['lastStreakRiskPushAnchorIso'] as String?,
      regulatorAuditOverdueNotifiedKeys:
          (json['regulatorAuditOverdueNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      regulatorContractRequestNotifiedKeys:
          (json['regulatorContractRequestNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      athleteContractRequestRejectedNotifiedKeys:
          (json['athleteContractRequestRejectedNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      athleteContractActivatedNotifiedKeys:
          (json['athleteContractActivatedNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      athleteProThresholdNotifiedKeys:
          (json['athleteProThresholdNotifiedKeys'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      lastMarketGoalActionAtIso:
          json['lastMarketGoalActionAtIso'] as String?,
      lastMarketGoalReminderAnchorIso:
          json['lastMarketGoalReminderAnchorIso'] as String?,
      attentionConfig: json['attentionConfig'] != null
          ? AttentionConfig.fromJson(
              Map<String, dynamic>.from(json['attentionConfig'] as Map),
            )
          : null,
      attentionEntries: (json['attentionEntries'] as List<dynamic>?)
              ?.map(
                (e) => AttentionEntry.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
      attentionStreakNotifiedKeys:
          (json['attentionStreakNotifiedKeys'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      kpiSkills: (json['kpiSkills'] as List<dynamic>?)
              ?.map((e) => KpiSkill.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      kpiGoals: (json['kpiGoals'] as List<dynamic>?)
              ?.map((e) => KpiGoal.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      kpiEntries: (json['kpiEntries'] as List<dynamic>?)
              ?.map((e) => KpiEntry.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      kpiStreaks: (json['kpiStreaks'] as List<dynamic>?)
              ?.map((e) => KpiStreak.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      kpiGoalChangeRequests: (json['kpiGoalChangeRequests'] as List<dynamic>?)
              ?.map((e) => KpiGoalChangeRequest.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ))
              .toList() ??
          const [],
      kpiSkipCounters: _decodeKpiSkipCounters(json['kpiSkipCounters']),
      kpiStreakRewardNotifiedKeys:
          (json['kpiStreakRewardNotifiedKeys'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  static Map<String, int>? _decodeKpiSkipCounters(Object? raw) {
    if (raw == null || raw is! Map) return null;
    final out = <String, int>{};
    for (final e in raw.entries) {
      final v = e.value;
      if (v == null) continue;
      out[e.key.toString()] = (v as num).toInt();
    }
    return out.isEmpty ? null : out;
  }

  /// Безопасный разбор: только объект с строковыми путями; иначе null (пустая карта через геттер).
  static Map<String, String>? _decodeScheduleSlotProofPhotoPaths(Object? raw) {
    if (raw == null) return null;
    if (raw is! Map) return null;
    final out = <String, String>{};
    for (final e in raw.entries) {
      final v = e.value;
      if (v == null) continue;
      final path = v.toString();
      if (path.isEmpty) continue;
      out[e.key.toString()] = path;
    }
    return out.isEmpty ? null : Map<String, String>.from(out);
  }
}

enum AuditDecision { approved, rejected }

class AuditHistoryEntry {
  const AuditHistoryEntry({
    required this.categoryId,
    required this.subcategoryTitle,
    required this.dayIndex,
    required this.hour,
    required this.minute,
    required this.rewardMH,
    this.submittedAtIso,
    required this.decidedAtIso,
    required this.decision,
  });

  final String categoryId;
  final String subcategoryTitle;
  final int dayIndex;
  final int hour;
  final int minute;
  final int rewardMH;
  final String? submittedAtIso;
  final String decidedAtIso;
  final AuditDecision decision;

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'subcategoryTitle': subcategoryTitle,
    'dayIndex': dayIndex,
    'hour': hour,
    'minute': minute,
    'rewardMH': rewardMH,
    'submittedAtIso': submittedAtIso,
    'decidedAtIso': decidedAtIso,
    'decision': decision.name,
  };

  static AuditHistoryEntry fromJson(Map<String, dynamic> json) {
    final decisionRaw = json['decision'] as String? ?? 'approved';
    final decision = decisionRaw == AuditDecision.rejected.name
        ? AuditDecision.rejected
        : AuditDecision.approved;
    return AuditHistoryEntry(
      categoryId: json['categoryId'] as String? ?? '',
      subcategoryTitle: json['subcategoryTitle'] as String? ?? '',
      dayIndex: (json['dayIndex'] as num?)?.toInt() ?? 0,
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      rewardMH: (json['rewardMH'] as num?)?.toInt() ?? 0,
      submittedAtIso: json['submittedAtIso'] as String?,
      decidedAtIso: json['decidedAtIso'] as String? ?? '',
      decision: decision,
    );
  }
}

/// Запись отправленного утреннего push-отчёта (сценарий 3).
///
/// Хранится отдельно от [AuditHistoryEntry] — это лог пушей для аналитики
/// и графиков продуктивности вкладов, а не решение по конкретному слоту.
class DailySummaryPushEntry {
  const DailySummaryPushEntry({
    required this.summaryForDateIso,
    required this.completionPercent,
    required this.plannedCount,
    required this.completedCount,
    required this.sentAtIso,
    required this.companionId,
    required this.notificationBody,
  });

  /// Календарный день (yyyy-mm-dd), за который посчитан отчёт (вчера).
  final String summaryForDateIso;

  /// Доля выполненных плановых вкладов за день, 0–100.
  final int completionPercent;

  /// Сколько вкладов было запланировано в этот день.
  final int plannedCount;

  /// Сколько из них выполнено (подтверждено/отправлено).
  final int completedCount;

  /// Когда отправлен push (ISO-8601, local).
  final String sentAtIso;

  /// Компаньон, от лица которого отправлен пуш ('neil' / 'nilli').
  final String companionId;

  /// Текст отправленного push-уведомления (для этой роли/устройства).
  final String notificationBody;

  Map<String, dynamic> toJson() => {
    'summaryForDateIso': summaryForDateIso,
    'completionPercent': completionPercent,
    'plannedCount': plannedCount,
    'completedCount': completedCount,
    'sentAtIso': sentAtIso,
    'companionId': companionId,
    'notificationBody': notificationBody,
  };

  static DailySummaryPushEntry fromJson(Map<String, dynamic> json) {
    return DailySummaryPushEntry(
      summaryForDateIso: json['summaryForDateIso'] as String? ?? '',
      completionPercent: (json['completionPercent'] as num?)?.toInt() ?? 0,
      plannedCount: (json['plannedCount'] as num?)?.toInt() ?? 0,
      completedCount: (json['completedCount'] as num?)?.toInt() ?? 0,
      sentAtIso: json['sentAtIso'] as String? ?? '',
      companionId: json['companionId'] as String? ?? 'neil',
      notificationBody: json['notificationBody'] as String? ?? '',
    );
  }

  /// Миграция из старого формата (саммари внутри auditHistory).
  static DailySummaryPushEntry fromLegacyAudit(Map<String, dynamic> json) {
    return DailySummaryPushEntry(
      summaryForDateIso: json['summaryForDateIso'] as String? ?? '',
      completionPercent: (json['completionPercent'] as num?)?.toInt() ?? 0,
      plannedCount: 0,
      completedCount: 0,
      sentAtIso: json['decidedAtIso'] as String? ?? '',
      companionId: json['companionId'] as String? ?? 'neil',
      notificationBody: json['notificationBody'] as String? ?? '',
    );
  }
}

/// Статус запроса контракта от атлета.
enum ContractRequestStatus { pending, rejected }

/// Запрос от атлета на добавление нового контракта в «Рынок».
class ContractRequestItem {
  const ContractRequestItem({
    required this.rewardName,
    this.imagePath,
    this.sportEmoji,
    required this.requestedAtIso,
    this.status = ContractRequestStatus.pending,
    this.rejectedAtIso,
  });

  final String rewardName;
  final String? imagePath;
  final String? sportEmoji;
  final String requestedAtIso;
  final ContractRequestStatus status;
  final String? rejectedAtIso;

  bool get isPending => status == ContractRequestStatus.pending;
  bool get isRejected => status == ContractRequestStatus.rejected;

  Map<String, dynamic> toJson() => {
    'rewardName': rewardName,
    'imagePath': imagePath,
    'sportEmoji': sportEmoji,
    'requestedAtIso': requestedAtIso,
    'status': status.name,
    if (rejectedAtIso != null) 'rejectedAtIso': rejectedAtIso,
  };

  static ContractRequestItem fromJson(Map<String, dynamic> json) {
    final statusRaw = json['status'] as String?;
    final status = statusRaw == ContractRequestStatus.rejected.name
        ? ContractRequestStatus.rejected
        : ContractRequestStatus.pending;
    return ContractRequestItem(
      rewardName: json['rewardName'] as String? ?? '',
      imagePath: json['imagePath'] as String?,
      sportEmoji: json['sportEmoji'] as String?,
      requestedAtIso: json['requestedAtIso'] as String? ?? '',
      status: status,
      rejectedAtIso: json['rejectedAtIso'] as String?,
    );
  }
}

/// Одна цель (смарт-контракт) в блоке «Смарт-контракты».
class SmartContractGoal {
  SmartContractGoal({
    required this.title,
    required this.currentCoins,
    required this.targetCoins,
    this.iconDataName,
    this.imagePath,
    this.sportEmoji,
    bool? approvedOnMarket,
  }) : _approvedOnMarket = approvedOnMarket;

  final String title;
  final int currentCoins;
  final int targetCoins;

  /// Имя иконки (например 'sports_soccer_rounded') для сериализации.
  final String? iconDataName;

  /// Фото награды (локальный путь), если задано при создании.
  final String? imagePath;

  /// Эмодзи иконки вида спорта (если без фото).
  final String? sportEmoji;

  final bool? _approvedOnMarket;

  /// Контракт уже одобрен регулятором для рынка (атлет может «получить награду»).
  /// Новые контракты от регулятора создаются с `false`, после «Подтвердить» — `true`.
  /// Контракты после одобрения запроса атлета сразу с `true`.
  /// Если поля нет в JSON или там null — считается `true` (совместимость со старыми данными).
  bool get approvedOnMarket => _approvedOnMarket ?? true;

  /// Доля баланса NC к цене цели (0.0–1.0). Один баланс отражается на каждой карточке.
  double progressFromBalanceNc(int balanceNc) {
    if (targetCoins <= 0) return 0.0;
    return (balanceNc / targetCoins).clamp(0.0, 1.0);
  }

  /// Процент к цене цели (0–100); при балансе >= цены — 100.
  int progressPercentFromBalanceNc(int balanceNc) {
    if (targetCoins <= 0) return 0;
    return (progressFromBalanceNc(balanceNc) * 100).round();
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'currentCoins': currentCoins,
    'targetCoins': targetCoins,
    'iconDataName': iconDataName,
    'imagePath': imagePath,
    'sportEmoji': sportEmoji,
    'approvedOnMarket': _approvedOnMarket ?? true,
  };

  static bool? _nullableBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    return null;
  }

  static SmartContractGoal fromJson(Map<String, dynamic> json) {
    return SmartContractGoal(
      title: json['title'] as String? ?? '',
      currentCoins: json['currentCoins'] as int? ?? 0,
      targetCoins: json['targetCoins'] as int? ?? 0,
      iconDataName: json['iconDataName'] as String?,
      imagePath: json['imagePath'] as String?,
      sportEmoji: json['sportEmoji'] as String?,
      approvedOnMarket: _nullableBool(json['approvedOnMarket']),
    );
  }
}

// ─── Детектор транзакций ────────────────────────────────────────────────────

/// Настройки модуля «Детектор транзакций» (задаёт родитель при активации).
class AttentionConfig {
  const AttentionConfig({
    required this.dailyNc,
    this.streakLength = 7,
    required this.streakRewardNc,
    this.notificationHour = 20,
    this.notificationMinute = 0,
  });

  /// NC за один ежедневный чекин.
  final int dailyNc;

  /// Сколько дней подряд образуют стрик (по умолчанию 7).
  final int streakLength;

  /// Бонус NC за завершение стрика.
  final int streakRewardNc;

  /// Час вечернего напоминания (локальное время, 0–23).
  final int notificationHour;

  /// Минуты вечернего напоминания (0 / 15 / 30 / 45).
  final int notificationMinute;

  AttentionConfig copyWith({
    int? dailyNc,
    int? streakLength,
    int? streakRewardNc,
    int? notificationHour,
    int? notificationMinute,
  }) {
    return AttentionConfig(
      dailyNc: dailyNc ?? this.dailyNc,
      streakLength: streakLength ?? this.streakLength,
      streakRewardNc: streakRewardNc ?? this.streakRewardNc,
      notificationHour: notificationHour ?? this.notificationHour,
      notificationMinute: notificationMinute ?? this.notificationMinute,
    );
  }

  Map<String, dynamic> toJson() => {
    'dailyNc': dailyNc,
    'streakLength': streakLength,
    'streakRewardNc': streakRewardNc,
    'notificationHour': notificationHour,
    'notificationMinute': notificationMinute,
  };

  static AttentionConfig fromJson(Map<String, dynamic> json) {
    return AttentionConfig(
      dailyNc: (json['dailyNc'] as num?)?.toInt() ?? 3,
      streakLength: (json['streakLength'] as num?)?.toInt() ?? 7,
      streakRewardNc: (json['streakRewardNc'] as num?)?.toInt() ?? 50,
      notificationHour: (json['notificationHour'] as num?)?.toInt() ?? 20,
      notificationMinute: (json['notificationMinute'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Одна запись «Детектора транзакций» (атлет заполняет вечером, один раз в день).
///
/// Инвариант: [awesomenessCoins] + [dreamsCoins] + [nonsenseCoins] == 10.
class AttentionEntry {
  const AttentionEntry({
    required this.awesomenessCoins,
    required this.dreamsCoins,
    required this.nonsenseCoins,
    required this.dateIso,
    required this.createdAtIso,
    this.parentComment,
  });

  /// Монеты на «Крутость» — спорт, достижения, качественные усилия (0–10).
  final int awesomenessCoins;

  /// Монеты на «Мечты» — цели, планы, вдохновение (0–10).
  final int dreamsCoins;

  /// Монеты на «Фигню» — отвлечения, бесполезное время (0–10).
  final int nonsenseCoins;

  /// Дата записи (yyyy-mm-dd). Уникальна: один чекин в день.
  final String dateIso;

  /// Время создания записи (ISO 8601).
  final String createdAtIso;

  /// Комментарий родителя после просмотра записи.
  final String? parentComment;

  Map<String, dynamic> toJson() => {
    'awesomenessCoins': awesomenessCoins,
    'dreamsCoins': dreamsCoins,
    'nonsenseCoins': nonsenseCoins,
    'dateIso': dateIso,
    'createdAtIso': createdAtIso,
    'parentComment': parentComment,
  };

  static AttentionEntry fromJson(Map<String, dynamic> json) {
    return AttentionEntry(
      awesomenessCoins: (json['awesomenessCoins'] as num?)?.toInt() ?? 0,
      dreamsCoins: (json['dreamsCoins'] as num?)?.toInt() ?? 0,
      nonsenseCoins: (json['nonsenseCoins'] as num?)?.toInt() ?? 10,
      dateIso: json['dateIso'] as String? ?? '',
      createdAtIso: json['createdAtIso'] as String? ?? '',
      parentComment: json['parentComment'] as String?,
    );
  }
}
