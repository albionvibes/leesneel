/// Диапазоны id для запланированных напоминаний о слотах расписания.
abstract final class ScheduleReminderNotificationIds {
  /// Раннее напоминание (за 3 ч), еженедельное.
  static const int earlyRangeStart = 10000;
  static const int earlyRangeEnd = 15000;

  /// Last call (за 10 мин до слота), еженедельное.
  static const int lastCallRangeStart = 15000;
  static const int lastCallRangeEnd = 20000;

  static const int rangeStart = earlyRangeStart;
  static const int rangeEnd = lastCallRangeEnd;
}

/// Ежедневный отчёт за вчера (09:00 local).
abstract final class DailySummaryNotificationIds {
  static const int notificationId = 20001;
  static const int testNotificationId = 9997;
}

/// Реактивация после 24 ч без целевого действия.
abstract final class SilenceReactivationNotificationIds {
  static const int notificationId = 20002;
  static const int testNotificationId = 9996;
}

/// Новый вклад в очереди аудита у регулятора («нужно решение»).
abstract final class NewAuditNotificationIds {
  static const int notificationId = 20003;
  static const int testNotificationId = 9995;
}

/// Вклад подтверждён — push об успехе чемпиону.
abstract final class ContributionApprovedNotificationIds {
  static const int notificationId = 20004;
  static const int testNotificationId = 9994;
}

/// Вклад отклонён — push о доработке чемпиону.
abstract final class ContributionRejectedNotificationIds {
  static const int notificationId = 20005;
  static const int testNotificationId = 9993;
}

/// 2+ дня без подтверждённых вкладов — антикризисный push чемпиону.
abstract final class StreakRiskNotificationIds {
  static const int notificationId = 20006;
  static const int testNotificationId = 9992;
}

/// Вклады висят в аудите > 12 ч без решения — reminder регулятору.
abstract final class AuditOverdueNotificationIds {
  static const int notificationId = 20007;
  static const int testNotificationId = 9991;
}

/// Чемпион запросил новый контракт — push регулятору.
abstract final class ContractRequestNotificationIds {
  static const int notificationId = 20008;
  static const int testNotificationId = 9990;
}

/// Контракт подтверждён и активен на рынке — push чемпиону.
abstract final class ContractActivatedNotificationIds {
  static const int notificationId = 20009;
  static const int testNotificationId = 9989;
}

/// Достигнут порог PRO (80% / 90%) — milestone-push.
abstract final class ProThresholdNotificationIds {
  static const int notificationId = 20010;
  static const int testNotificationId = 9988;
}

/// Накопления есть, но давно нет действий на рынке/с целями — тихое напоминание.
abstract final class MarketGoalReminderNotificationIds {
  static const int notificationId = 20011;
  static const int testNotificationId = 9987;
}

/// Регулятор отклонил запрос контракта — push чемпиону.
abstract final class ContractRequestRejectedNotificationIds {
  static const int notificationId = 20012;
  static const int testNotificationId = 9986;
}

/// Чемпион запросил получение награды (баланс хватает) — push регулятору.
abstract final class RewardClaimRequestNotificationIds {
  static const int notificationId = 20013;
  static const int testNotificationId = 9985;
}

/// Регулятор подтвердил получение награды — push чемпиону.
abstract final class RewardClaimApprovedNotificationIds {
  static const int notificationId = 20014;
  static const int testNotificationId = 9984;
}

/// Регулятор отклонил заявку на получение награды — push чемпиону.
abstract final class RewardClaimRejectedNotificationIds {
  static const int notificationId = 20015;
  static const int testNotificationId = 9983;
}

