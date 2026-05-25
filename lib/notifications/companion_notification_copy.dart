import '../companion_copy.dart';

/// Тексты локальных push-уведомлений от компаньона (Нил / Нилли).
class CompanionNotificationCopy {
  CompanionNotificationCopy._();

  static String scheduleReminderTitle(String companionId) =>
      CompanionCopy.firstName(companionId);

  /// Напоминание за 3 часа до слота расписания (сценарий 1).
  static String scheduleReminderBody({
    required String companionId,
    required String categoryTitle,
  }) {
    final category = categoryTitle.trim();
    if (companionId == 'nilli') {
      return 'Чемпионка, скоро вклад "$category". '
          'Один вклад сегодня — плюс к твоему стрику 🔥 — Нилли';
    }
    return 'Чемпион, через 3 часа вклад по плану: "$category". '
        'Держи темп и отправь вклад на аудит. — Нил';
  }
}
