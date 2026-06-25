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

  /// 24 часа без целевого действия (сценарий 4).
  static String silenceReactivationBody({
    required String companionId,
    required bool isRegulator,
  }) {
    final isNilli = companionId == 'nilli';

    if (isRegulator) {
      return isNilli
          ? '24 часа без шагов в системе. Давай перезапустим ритм: '
              'настрой график и подтверди ближайшие вклады. — Нилли'
          : 'Регулятор, 24 часа без управленческих действий. '
              'Обнови вклад/расписание и верни Чемпиона в темп. — Нил';
    }

    return isNilli
        ? 'Я рядом 💚 Уже 24 часа тишины — сделай один вклад, '
            'и снова войдешь в ритм. — Нилли'
        : 'Чемпион, уже 24 часа без действий в системе. '
            'Рынок не ждет! Начни с одного вклада сегодня. — Нил';
  }

  /// Новый вклад появился в очереди аудита регулятора (сценарий 5).
  static String newAuditBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'В аудите новый вклад. Твоя быстрая обратная связь '
          'укрепляет команду 💖. — Нилли';
    }
    return 'Новый вклад на проверке. Дай решение, '
        'чтобы не подводить команду! 💪 — Нил';
  }

  /// Вклад подтверждён — push об успехе чемпиону (сценарий 6).
  static String contributionApprovedBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Подтверждено ✅ Отличная работа! '
          'Монеты в сейфе, капитал преумножен. 💰💅 — Нилли';
    }
    return 'Вклад подтвержден! Монеты начислены. '
        'Так строится капитал! 💪💰 — Нил';
  }

  /// Вклад отклонён — мягкий push с призывом пересдать (сценарий 7).
  static String contributionRejectedBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Доработай и перезагрузи вклад. '
          'Это не шаг назад, а настройка курса. 💖 — Нилли';
    }
    return 'Вклад вернули на доработку. Исправь и отправь снова. '
        'Нос по ветру, Чемп. 💪 — Нил';
  }

  /// 2+ дня без подтверждённых вкладов — антикризисный push (сценарий 8).
  static String streakRiskBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Звездочка, я соскучилась! Нужен всего один вклад сегодня — '
          'и мы снова огонь 🧚🔥 — Нилли';
    }
    return 'Чемп, пауза затянулась. Рынок кипит! '
        'Нам нужен камбек! 💪 — Нил';
  }

  /// Вклады висят в аудите > 12 ч без решения — reminder регулятору (сценарий 9).
  static String auditOverdueBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Звездочка ждет обратной связи. '
          'Закроем аудит и сохраним темп. 💖 — Нилли';
    }
    return 'Загляни в ожидающие вклады, там есть на что взглянуть. 💪 '
        'Не подводи пожалуйста команду! — Нил';
  }

  /// Чемпион запросил новый контракт — push регулятору (сценарий 10).
  static String contractRequestBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Цель от Чемпиона уже ждет. Подключайся к росту 🚀 — Нилли';
    }
    return 'Загляни на Рынок 👁️, Чемп запросил новый контракт! 🤛 — Нил';
  }

  /// Контракт подтверждён и активен на рынке — push чемпиону (сценарий 11).
  static String contractActivatedBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Новая цель открыта ✨ '
          'Начинаем путь к награде уже сегодня. — Нилли';
    }
    return 'Новый контракт активирован и ждет тебя на рынке! 🤛 — Нил';
  }

  /// Запрос контракта отклонён регулятором — push чемпиону.
  static String contractRequestRejectedBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Регулятор отклонил запрос на контракт. '
          'Подумай ещё — действительно ли тебе это нужно! — Нилли';
    }
    return 'Регулятор отклонил запрос на контракт. '
        'Подумай ещё — действительно ли тебе это нужно! — Нил';
  }

  /// Достигнут порог PRO — milestone-push (сценарий 12).
  static String proThresholdBody({
    required String companionId,
    required int proPercent,
  }) {
    if (companionId == 'nilli') {
      return 'PRO на высоте: $proPercent% 🎉 '
          'Ты в сильной форме, продолжай! — Нилли';
    }
    return 'PRO $proPercent%! Ты открыл новый уровень преимуществ. '
        'Отличная дисциплина. — Нил';
  }

  /// Накопления есть, но давно нет действий на рынке/с целями (сценарий 13).
  static String marketGoalReminderBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Ты уже накопил базу. '
          'Давай доведем цель до результата 🏁 — Нилли';
    }
    return 'Монеты уже работают на твою цель. '
        'Проверь рынок и следующий шаг к награде. — Нил';
  }

  /// Вечернее напоминание заполнить Детектор транзакций (сценарий 14).
  static String detectorReminderBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Пора фиксировать день! Куда ушли твои 10 монеток внимания? — Нилли 💖';
    }
    return 'Вечерний чекин, Чемп! Распредели 10 монет внимания — '
        'за день многое случилось. — Нил 💪';
  }

  /// Стрик Детектора выполнен — push чемпиону с поздравлением (сценарий 15).
  static String detectorStreakCompleteBody({
    required String companionId,
    required int streakDays,
    required int bonusNc,
  }) {
    if (companionId == 'nilli') {
      return '$streakDays дней осознанности подряд! Бонус +$bonusNc NC. '
          'Ты — Капитальная Красавчик 🌸 — Нилли';
    }
    return '$streakDays дней Детектора подряд — стрик! Бонус +$bonusNc NC на сейф. '
        'Реальный Тигр в деле 🔥 — Нил';
  }

  // ─── KPI-Дневник ────────────────────────────────────────────────────────────

  /// KPI-Дневник активирован родителем — push атлету.
  static String kpiActivatedBody({
    required String companionId,
    required String parentName,
    required String skillName,
    required double targetValue,
    required String unit,
    required int streakLength,
    required int rewardNc,
  }) {
    final target = targetValue % 1 == 0
        ? targetValue.toInt().toString()
        : targetValue.toString();
    if (companionId == 'nilli') {
      return '$parentName запустила KPI-Дневник. Твоя цель: $target $unit. '
          'Заработай $rewardNc NC за $streakLength подряд! — Нилли 💖';
    }
    return '$parentName запустил KPI-Дневник. Твоя цель: $target $unit. '
        'Заработай $rewardNc NC за $streakLength подряд! — Нил 💪';
  }

  /// Стрик KPI завершён — push атлету.
  static String kpiStreakRewardBody({
    required String companionId,
    required int streakLength,
    required int rewardNc,
  }) {
    if (companionId == 'nilli') {
      return '🔥 $streakLength подряд! +$rewardNc NC начислено. '
          'Ты растёшь! — Нилли 💖';
    }
    return '🔥 $streakLength подряд! +$rewardNc NC на сейф. '
        'Вот это темп, Чемп! — Нил 💪';
  }

  /// Margin Call KPI: 3 пропуска подряд — push атлету.
  static String kpiMarginCallBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'KPI — это наше золото. Без замеров нет роста. '
          'Вернись к дневнику сегодня! — Нилли 💖';
    }
    return 'Чемп! KPI — это наше золото. Без замеров нет роста. '
        'Вернись к дневнику сегодня! — Нил 💪';
  }

  /// Предложена смена цели KPI — push другому участнику.
  static String kpiGoalChangeProposalBody({
    required String companionId,
    required String proposerName,
    required double oldTarget,
    required double newTarget,
    required String unit,
  }) {
    String fmt(double v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toString();
    if (companionId == 'nilli') {
      return '$proposerName предлагает изменить цель: ${fmt(oldTarget)} → ${fmt(newTarget)} $unit. '
          'Зайди и прими решение! — Нилли 💖';
    }
    return '$proposerName предлагает изменить цель: ${fmt(oldTarget)} → ${fmt(newTarget)} $unit. '
        'Зайди и прими решение! — Нил 💪';
  }

  /// Смена цели KPI принята — push обоим.
  static String kpiGoalAcceptedBody({
    required String companionId,
    required double newTarget,
    required String unit,
  }) {
    final fmt = newTarget % 1 == 0
        ? newTarget.toInt().toString()
        : newTarget.toString();
    if (companionId == 'nilli') {
      return 'Цель обновлена: $fmt $unit. Стрик обнулён, начинаем заново! — Нилли 💖';
    }
    return 'Цель обновлена: $fmt $unit. Стрик обнулён, начинаем заново! — Нил 💪';
  }

  /// Родитель оставил комментарий к записи KPI — push атлету.
  static String kpiParentCommentBody({required String companionId}) {
    if (companionId == 'nilli') {
      return 'Нилли передала слово от родителя — загляни в KPI-Дневник! — Нилли 💖';
    }
    return 'Родитель прокомментировал твою тренировку — загляни в KPI-Дневник! — Нил 💪';
  }
}
