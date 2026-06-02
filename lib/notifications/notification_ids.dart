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
