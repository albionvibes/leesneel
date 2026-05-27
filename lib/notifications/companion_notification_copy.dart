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

  /// Срочное напоминание за 10 минут до начала слота (сценарий 2).
  static String scheduleLastCallBody({
    required String companionId,
    required String contributionTitle,
  }) {
    final name = contributionTitle.trim();
    if (companionId == 'nilli') {
      return 'До старта осталось 10 минут. Забирай свой вклад сегодня — Нилли. 💗';
    }
    return 'Скоро старт, Чемп: "$name" через 10 минут. '
        'Включаем режим Реального Тигра! — Нил. 💪';
  }

  /// Утренний отчёт за вчера (сценарий 3): % выполнения плановых вкладов.
  static String dailySummaryBody({
    required String companionId,
    required int completionPercent,
    required bool isRegulator,
  }) {
    final percent = completionPercent.clamp(0, 100);
    if (isRegulator) {
      if (companionId == 'nilli') {
        return 'Утренний отчёт: вчера Чемпионка закрыла $percent% '
            'плановых вкладов по календарю. — Нилли';
      }
      return 'Утренний отчёт: вчера Чемпион выполнил $percent% '
          'плановых вкладов по календарю. — Нил';
    }
    if (companionId == 'nilli') {
      return 'Вчера ты закрыла $percent% плановых вкладов. '
          'Сегодня держим темп — Нилли 🔥';
    }
    return 'Вчера выполнено $percent% плановых вкладов по календарю. '
        'Сегодня добиваем план — Нил 💪';
  }
}
