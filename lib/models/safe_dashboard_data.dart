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
    this.depositCategories = const [],
    this.scheduleEvents = const [],
    this.scheduleSlotPhotoUploadedKeys = const [],
  });

  /// Баланс в Монетах Нила (NC).
  final int balanceNc;

  /// Подряд дней с вкладами (серия).
  final int streakDays;

  /// Прогресс PRO (0.0..1.0), отображается как процент.
  final double proPercent;

  /// Локальная дата (yyyy-mm-dd), когда был последний одобренный вклад.
  final String? lastApprovedContributionDateIso;

  /// Локальная дата последнего одобренного вклада, за которую уже применен штраф -1% за 2 пропуска.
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

  /// Сохранённые категории и стоимость вкладов (для родителя и ребёнка).
  final List<DepositCategory> depositCategories;

  /// Сохранённый график вкладов (события расписания).
  final List<SafeScheduleEvent> scheduleEvents;

  /// Ключи слотов [SafeScheduleEvent.scheduleSlotKey], по которым атлет отправил фото на проверку.
  final List<String> scheduleSlotPhotoUploadedKeys;

  SafeDashboardData copyWith({
    int? balanceNc,
    int? streakDays,
    double? proPercent,
    String? lastApprovedContributionDateIso,
    String? lastTwoDayMissPenaltyAnchorDateIso,
    bool? contributionCostConfigured,
    bool? scheduleConfigured,
    int? contractsCount,
    int? pendingDepositsCount,
    List<SmartContractGoal>? smartContracts,
    List<DepositCategory>? depositCategories,
    List<SafeScheduleEvent>? scheduleEvents,
    List<String>? scheduleSlotPhotoUploadedKeys,
  }) {
    return SafeDashboardData(
      balanceNc: balanceNc ?? this.balanceNc,
      streakDays: streakDays ?? this.streakDays,
      proPercent: proPercent ?? this.proPercent,
      lastApprovedContributionDateIso:
          lastApprovedContributionDateIso ??
          this.lastApprovedContributionDateIso,
      lastTwoDayMissPenaltyAnchorDateIso:
          lastTwoDayMissPenaltyAnchorDateIso ??
          this.lastTwoDayMissPenaltyAnchorDateIso,
      contributionCostConfigured:
          contributionCostConfigured ?? this.contributionCostConfigured,
      scheduleConfigured: scheduleConfigured ?? this.scheduleConfigured,
      contractsCount: contractsCount ?? this.contractsCount,
      pendingDepositsCount: pendingDepositsCount ?? this.pendingDepositsCount,
      smartContracts: smartContracts ?? this.smartContracts,
      depositCategories: depositCategories ?? this.depositCategories,
      scheduleEvents: scheduleEvents ?? this.scheduleEvents,
      scheduleSlotPhotoUploadedKeys:
          scheduleSlotPhotoUploadedKeys ?? this.scheduleSlotPhotoUploadedKeys,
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
    'depositCategories': depositCategories.map((e) => e.toJson()).toList(),
    'scheduleEvents': scheduleEvents.map((e) => e.toJson()).toList(),
    'scheduleSlotPhotoUploadedKeys': scheduleSlotPhotoUploadedKeys,
  };

  static SafeDashboardData fromJson(Map<String, dynamic> json) {
    final list = json['smartContracts'] as List<dynamic>?;
    final catList = json['depositCategories'] as List<dynamic>?;
    final scheduleList = json['scheduleEvents'] as List<dynamic>?;
    final photoKeys = json['scheduleSlotPhotoUploadedKeys'] as List<dynamic>?;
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
    );
  }
}

/// Одна цель (смарт-контракт) в блоке «Смарт-контракты».
class SmartContractGoal {
  const SmartContractGoal({
    required this.title,
    required this.currentCoins,
    required this.targetCoins,
    this.iconDataName,
  });

  final String title;
  final int currentCoins;
  final int targetCoins;

  /// Имя иконки (например 'sports_soccer_rounded') для сериализации.
  final String? iconDataName;

  double get progress =>
      targetCoins > 0 ? (currentCoins / targetCoins).clamp(0.0, 1.0) : 0.0;
  int get progressPercent => (progress * 100).round();

  Map<String, dynamic> toJson() => {
    'title': title,
    'currentCoins': currentCoins,
    'targetCoins': targetCoins,
    'iconDataName': iconDataName,
  };

  static SmartContractGoal fromJson(Map<String, dynamic> json) {
    return SmartContractGoal(
      title: json['title'] as String? ?? '',
      currentCoins: json['currentCoins'] as int? ?? 0,
      targetCoins: json['targetCoins'] as int? ?? 0,
      iconDataName: json['iconDataName'] as String?,
    );
  }
}
