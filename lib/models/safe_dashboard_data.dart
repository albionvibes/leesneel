import '../data/deposit_categories.dart';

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
    this.lastDailySummarySentForDateIso,
  }) : _scheduleSlotProofPhotoPaths = scheduleSlotProofPhotoPaths;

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

  /// История решений аудита по слотам (подтверждено/отклонено) и ежедневных саммари.
  final List<AuditHistoryEntry> auditHistory;

  /// Дата (yyyy-mm-dd), за которую уже отправлен/зафиксирован утренний отчёт.
  final String? lastDailySummarySentForDateIso;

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
    Object? lastDailySummarySentForDateIso = _unset,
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
      lastDailySummarySentForDateIso: identical(
            lastDailySummarySentForDateIso,
            _unset,
          )
          ? this.lastDailySummarySentForDateIso
          : lastDailySummarySentForDateIso as String?,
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
    'lastDailySummarySentForDateIso': lastDailySummarySentForDateIso,
  };

  static SafeDashboardData fromJson(Map<String, dynamic> json) {
    final list = json['smartContracts'] as List<dynamic>?;
    final pendingRequestList =
        json['pendingContractRequests'] as List<dynamic>?;
    final catList = json['depositCategories'] as List<dynamic>?;
    final scheduleList = json['scheduleEvents'] as List<dynamic>?;
    final photoKeys = json['scheduleSlotPhotoUploadedKeys'] as List<dynamic>?;
    final auditHistoryList = json['auditHistory'] as List<dynamic>?;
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
                .map(
                  (e) => AuditHistoryEntry.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : [],
      lastDailySummarySentForDateIso:
          json['lastDailySummarySentForDateIso'] as String?,
    );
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

enum AuditHistoryEntryKind { contribution, dailySummary }

class AuditHistoryEntry {
  const AuditHistoryEntry({
    this.kind = AuditHistoryEntryKind.contribution,
    required this.categoryId,
    required this.subcategoryTitle,
    required this.dayIndex,
    required this.hour,
    required this.minute,
    required this.rewardMH,
    this.submittedAtIso,
    required this.decidedAtIso,
    required this.decision,
    this.summaryForDateIso,
    this.completionPercent,
    this.notificationBody,
  });

  final AuditHistoryEntryKind kind;

  final String categoryId;
  final String subcategoryTitle;
  final int dayIndex;
  final int hour;
  final int minute;
  final int rewardMH;
  final String? submittedAtIso;
  final String decidedAtIso;
  final AuditDecision decision;

  /// Календарный день, за который посчитан отчёт (yyyy-mm-dd).
  final String? summaryForDateIso;

  /// Доля выполненных плановых вкладов за [summaryForDateIso], 0–100.
  final int? completionPercent;

  /// Текст отправленного push-отчёта.
  final String? notificationBody;

  bool get isDailySummary => kind == AuditHistoryEntryKind.dailySummary;

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'categoryId': categoryId,
    'subcategoryTitle': subcategoryTitle,
    'dayIndex': dayIndex,
    'hour': hour,
    'minute': minute,
    'rewardMH': rewardMH,
    'submittedAtIso': submittedAtIso,
    'decidedAtIso': decidedAtIso,
    'decision': decision.name,
    'summaryForDateIso': summaryForDateIso,
    'completionPercent': completionPercent,
    'notificationBody': notificationBody,
  };

  static AuditHistoryEntry fromJson(Map<String, dynamic> json) {
    final kindRaw = json['kind'] as String? ?? 'contribution';
    final kind = kindRaw == AuditHistoryEntryKind.dailySummary.name
        ? AuditHistoryEntryKind.dailySummary
        : AuditHistoryEntryKind.contribution;
    final decisionRaw = json['decision'] as String? ?? 'approved';
    final decision = decisionRaw == AuditDecision.rejected.name
        ? AuditDecision.rejected
        : AuditDecision.approved;
    return AuditHistoryEntry(
      kind: kind,
      categoryId: json['categoryId'] as String? ?? '',
      subcategoryTitle: json['subcategoryTitle'] as String? ?? '',
      dayIndex: (json['dayIndex'] as num?)?.toInt() ?? 0,
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      rewardMH: (json['rewardMH'] as num?)?.toInt() ?? 0,
      submittedAtIso: json['submittedAtIso'] as String?,
      decidedAtIso: json['decidedAtIso'] as String? ?? '',
      decision: decision,
      summaryForDateIso: json['summaryForDateIso'] as String?,
      completionPercent: (json['completionPercent'] as num?)?.toInt(),
      notificationBody: json['notificationBody'] as String?,
    );
  }
}

/// Запрос от атлета на добавление нового контракта в «Рынок».
class ContractRequestItem {
  const ContractRequestItem({
    required this.rewardName,
    this.imagePath,
    this.sportEmoji,
    required this.requestedAtIso,
  });

  final String rewardName;
  final String? imagePath;
  final String? sportEmoji;
  final String requestedAtIso;

  Map<String, dynamic> toJson() => {
    'rewardName': rewardName,
    'imagePath': imagePath,
    'sportEmoji': sportEmoji,
    'requestedAtIso': requestedAtIso,
  };

  static ContractRequestItem fromJson(Map<String, dynamic> json) {
    return ContractRequestItem(
      rewardName: json['rewardName'] as String? ?? '',
      imagePath: json['imagePath'] as String?,
      sportEmoji: json['sportEmoji'] as String?,
      requestedAtIso: json['requestedAtIso'] as String? ?? '',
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
