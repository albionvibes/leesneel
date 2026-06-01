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

  /// Утренний отчёт за вчера (сценарий 3): текст зависит от % выполнения и роли.
  static String dailySummaryBody({
    required String companionId,
    required int completionPercent,
    required bool isRegulator,
  }) {
    final percent = completionPercent.clamp(0, 100);
    final isNilli = companionId == 'nilli';

    if (percent >= 100) {
      if (isRegulator) {
        return isNilli
            ? 'Твой Чемпион — огонь! Вчера 100% вкладов закрыто ✨ '
                'Поддержи его добрым словом — пусть держит ритм! — Нилли'
            : 'Регулятор, ваш Чемпион вчера закрыл все вклады на 100%! '
                'Команда в полном темпе — отличный результат. 💪 — Нил';
      }
      return isNilli
          ? 'Ты супер! Вчера закрыли всё на 100% ✨ '
              'Давай сегодня повторим этот ритм! — Нилли'
          : 'Мощный день, Чемпион! Вчера ты был просто Капитальный Красачик '
              'и закрыл все вклады на 100%. Держим темп и усиливаем стрик 🔥 — Нил';
    }

    if (percent >= 51) {
      if (isRegulator) {
        return isNilli
            ? 'Чемпион сделал $percent% вкладов вчера 💖 Немного поддержки '
                'с твоей стороны — и завтра закроем всё! — Нилли'
            : 'Регулятор, вчера Чемпион закрыл $percent% вкладов. Хорошая база — '
                'еще немного, и выйдем на полный темп. 💪 — Нил';
      }
      return isNilli
          ? 'Классный прогресс: вчера сделали $percent% вкладов 💖 '
              'Сегодня закрепим успех! — Нилли'
          : 'Хорошая база, Чемпион: вчера закрыли $percent% вкладов. '
              'Чуть дожимаем — и выходим в полный темп 💪. — Нил';
    }

    if (percent >= 1) {
      if (isRegulator) {
        return isNilli
            ? 'Вчера $percent% вкладов — старт есть 💖 Загляни к Чемпиону и '
                'подбодри: вместе разгоним стрик! — Нилли'
            : 'Регулятор, вчера Чемпион выполнил $percent% вкладов. '
                'Проверьте расписание — есть пространство для роста. 💪 — Нил';
      }
      return isNilli
          ? 'Я вижу движение: вчера $percent% вкладов ✨ Давай сегодня сделаем '
              'сильнее и разгоним стрик! — Нилли.'
          : 'Старт есть: вчера взяли $percent%. Это уже шаг. Сегодня поднимем '
              'планку и войдем рабочий ритм 💪. — Нил';
    }

    if (isRegulator) {
      return isNilli
          ? 'Вчера было тихо… Загляни к своему Чемпиону 💚 '
              'Один вклад сегодня — и ритм восстановится. — Нилли'
          : 'Регулятор, вчера вкладов не было. Проверьте расписание и выйдите '
              'на связь с Чемпионом — вместе вернём темп. — Нил';
    }
    return isNilli
        ? 'Вчера было тихо… но новый день уже здесь 💖 '
            'Возвращаемся в ритм с первого вклада! — Нилли'
        : 'Вчера без вкладов — на рынке такое бывает. Сегодня жду тебя в строю, '
            'Чемп. Начнем хотя бы с одного шага! — Нил';
  }
}
