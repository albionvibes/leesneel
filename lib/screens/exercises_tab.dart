import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/kpi_models.dart';
import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/family_provider.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';
import 'detector_detail_screen.dart';
import 'detector_fill_sheet.dart';
import 'detector_setup_sheet.dart';
import 'kpi_diary_screen.dart';
import 'kpi_diary_parent_screen.dart';
import 'kpi_setup_sheet.dart';

/// Вкладка «Практики» — компактные карточки упражнений, тап → детальный экран.
class ExercisesTab extends StatelessWidget {
  const ExercisesTab({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safe = context.watch<SafeProvider>();
    final data = safe.data;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Практики',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Прокачка мета-навыков которые помогут будущему предпринимателю!',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 28),
          _DetectorCard(
            config: data.attentionConfig,
            entries: data.attentionEntries,
            profile: profile,
            safe: safe,
          ),
          const SizedBox(height: 16),
          _KpiDiaryCard(
            skills: data.kpiSkills,
            goals: data.kpiGoals,
            entries: data.kpiEntries,
            streaks: data.kpiStreaks,
            profile: profile,
            safe: safe,
          ),
        ],
      ),
    );
  }
}

// ─── Роутер карточки ────────────────────────────────────────────────────────

class _DetectorCard extends StatelessWidget {
  const _DetectorCard({
    required this.config,
    required this.entries,
    required this.profile,
    required this.safe,
  });

  final AttentionConfig? config;
  final List<AttentionEntry> entries;
  final UserProfile profile;
  final SafeProvider safe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final athleteName = context.read<FamilyProvider>().family?.athleteDisplayName;

    if (config == null) {
      return _DetectorCardInactive(profile: profile, green: green);
    }

    final todayIso = _todayIso();
    final todayEntry =
        entries.where((e) => e.dateIso == todayIso).firstOrNull;

    if (profile.isAthlete) {
      return _DetectorCardAthlete(
        config: config!,
        todayEntry: todayEntry,
        entries: entries,
        green: green,
        safe: safe,
        profile: profile,
        athleteName: athleteName ?? profile.displayName,
      );
    }

    return _DetectorCardRegulator(
      config: config!,
      todayEntry: todayEntry,
      entries: entries,
      green: green,
      safe: safe,
      profile: profile,
      athleteName: athleteName ?? 'Чемп',
    );
  }

  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }
}

// ─── Не активирован ─────────────────────────────────────────────────────────

class _DetectorCardInactive extends StatelessWidget {
  const _DetectorCardInactive({required this.profile, required this.green});

  final UserProfile profile;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final companionId = profile.companionId;
    final name = CompanionCopy.firstName(companionId);
    final isNilli = companionId == 'nilli';

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.psychology_outlined,
            title: 'Монеты Внимания',
            subtitle: isNilli
                ? 'Куда уходит валюта «Внимание» нашей чемпионки каждый день?'
                : 'Куда уходит валюта «Внимание» нашего чемпа каждый день?',
            green: green,
          ),
          const SizedBox(height: 16),

          // Компаньон объясняет ценность
          _CompanionLine(
            companionId: companionId,
            name: name,
            message: profile.isRegulator
                ? 'Мы платим только туда, куда уходит наше внимание. Отследите куда вы с чемпом платите своим вниманием: себе или покупаете всякую фигню?'
                : 'Жди — как только родитель настроит правила, ты будешь знать куда уходят твои 10 монет внимания каждый день.',
            green: green,
            theme: theme,
          ),

          if (profile.isRegulator) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: const Color(0xFF080D2A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => showDetectorSetupSheet(
                  context: context,
                  existingConfig: null,
                ),
                child: Text(
                  'Настроить Детектор',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF080D2A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Атлет — компактная карточка ─────────────────────────────────────────────

class _DetectorCardAthlete extends StatelessWidget {
  const _DetectorCardAthlete({
    required this.config,
    required this.todayEntry,
    required this.entries,
    required this.green,
    required this.safe,
    required this.profile,
    required this.athleteName,
  });

  final AttentionConfig config;
  final AttentionEntry? todayEntry;
  final List<AttentionEntry> entries;
  final Color green;
  final SafeProvider safe;
  final UserProfile profile;
  final String athleteName;

  int _computeCurrentStreak() {
    if (entries.isEmpty) return 0;
    final dates = entries.map((e) => e.dateIso).toSet();
    final now = DateTime.now();
    var check = DateTime(now.year, now.month, now.day);
    int streak = 0;
    while (true) {
      final iso =
          '${check.year.toString().padLeft(4, '0')}-'
          '${check.month.toString().padLeft(2, '0')}-'
          '${check.day.toString().padLeft(2, '0')}';
      if (!dates.contains(iso)) break;
      streak++;
      check = check.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static String _yesterdayIso() {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return '${yesterday.year.toString().padLeft(4, '0')}-'
        '${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alreadyFilled = todayEntry != null;
    final companionId = profile.companionId;
    final name = CompanionCopy.firstName(companionId);

    final currentStreak = _computeCurrentStreak();
    final isAtRisk =
        DateTime.now().hour >= 18 && !alreadyFilled && currentStreak > 0;

    final yesterdayEntry =
        entries.where((e) => e.dateIso == _yesterdayIso()).firstOrNull;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetectorDetailScreen(
            config: config,
            safe: safe,
            profile: profile,
            athleteName: athleteName,
          ),
        ),
      ),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        border: isAtRisk
            ? Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                width: 2,
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              icon: Icons.psychology_outlined,
              title: 'Монеты Внимания',
              subtitle: alreadyFilled ? 'Сегодня чекин выполнен ✓' : 'Вечерний чекин',
              subtitleColor:
                  alreadyFilled ? green.withValues(alpha: 0.8) : null,
              green: green,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!alreadyFilled)
                    GestureDetector(
                      onTap: () => showDetectorFillSheet(
                        context: context,
                        config: config,
                        safeProvider: safe,
                        companionIdOverride: companionId,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: green.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: green.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, color: green, size: 13),
                            const SizedBox(width: 3),
                            Text(
                              'Записать',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: green,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  _StreakBadge(
                    entries: entries,
                    streakLength: config.streakLength,
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.25),
                    size: 18,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Компаньон — 1 строка
            _CompanionLine(
              companionId: companionId,
              name: name,
              message: alreadyFilled
                  ? 'Отлично, чемп! Вот куда ушёл твой день - смотри детали внутри.'
                  : 'Распредели свои сегодняшние 10 монет внимания и получи ${config.dailyNc} Монет Нила!',
              green: green,
              theme: theme,
            ),

            // Streak-at-risk предупреждение
            if (isAtRisk) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Стрик горит! Успей записать до конца дня',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],

            // Мини-бар распределения если заполнено
            if (alreadyFilled) ...[
              const SizedBox(height: 12),
              _MiniBar(
                awesomeness: todayEntry!.awesomenessCoins,
                dreams: todayEntry!.dreamsCoins,
                nonsense: todayEntry!.nonsenseCoins,
              ),
            ],

            // Дельта «Вчера» — если сегодня ещё не заполнено
            if (!alreadyFilled && yesterdayEntry != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Вчера: ',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  Text(
                    '${yesterdayEntry.awesomenessCoins}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF16FF76).withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '🏆  ${yesterdayEntry.dreamsCoins}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF60A5FA).withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '⭐  ${yesterdayEntry.nonsenseCoins}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFC4848).withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '🗑',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Регулятор — компактная карточка ─────────────────────────────────────────

class _DetectorCardRegulator extends StatelessWidget {
  const _DetectorCardRegulator({
    required this.config,
    required this.todayEntry,
    required this.entries,
    required this.green,
    required this.safe,
    required this.profile,
    required this.athleteName,
  });

  final AttentionConfig config;
  final AttentionEntry? todayEntry;
  final List<AttentionEntry> entries;
  final Color green;
  final SafeProvider safe;
  final UserProfile profile;
  final String athleteName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final companionId = profile.companionId;
    final name = CompanionCopy.firstName(companionId);
    final isNilli = companionId == 'nilli';
    final hasFilled = todayEntry != null;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetectorDetailScreen(
            config: config,
            safe: safe,
            profile: profile,
            athleteName: athleteName,
          ),
        ),
      ),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              icon: Icons.psychology_outlined,
              title: 'Монеты Внимания',
              subtitle: hasFilled
                  ? 'Атлет заполнил сегодня ✓'
                  : 'Атлет ещё не заполнил',
              subtitleColor: hasFilled
                  ? green.withValues(alpha: 0.8)
                  : Colors.white.withValues(alpha: 0.4),
              green: green,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StreakBadge(
                    entries: entries,
                    streakLength: config.streakLength,
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.25),
                    size: 18,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Компаньон
            _CompanionLine(
              companionId: companionId,
              name: name,
              message: hasFilled
                  ? 'Смотри куда ушло внимание ${isNilli ? "спортсменки" : "спортсмена"} сегодня - данные готовы.'
                  : 'Сегодня данных ещё нет. Но я схожу к чемпу, чтобы напомнить.',
              green: green,
              theme: theme,
            ),

            // Мини-бар если заполнено
            if (hasFilled) ...[
              const SizedBox(height: 12),
              _MiniBar(
                awesomeness: todayEntry!.awesomenessCoins,
                dreams: todayEntry!.dreamsCoins,
                nonsense: todayEntry!.nonsenseCoins,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Компаньон-строка ────────────────────────────────────────────────────────

class _CompanionLine extends StatelessWidget {
  const _CompanionLine({
    required this.companionId,
    required this.name,
    required this.message,
    required this.green,
    required this.theme,
  });

  final String companionId;
  final String name;
  final String message;
  final Color green;
  final ThemeData theme;

  static String _asset(String id) =>
      id == 'nilli' ? 'assets/img/companion_nilli.jpg' : 'assets/img/companion_neil.jpg';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            _asset(companionId),
            width: 28,
            height: 28,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(child: Text('🦊', style: TextStyle(fontSize: 14))),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$name: ',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Общие виджеты ──────────────────────────────────────────────────────────

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.green,
    this.subtitleColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color green;
  final Color? subtitleColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: green, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: subtitleColor ??
                      Colors.white.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.entries, required this.streakLength});

  final List<AttentionEntry> entries;
  final int streakLength;

  @override
  Widget build(BuildContext context) {
    final streak = _computeStreak();
    if (streak == 0) return const SizedBox.shrink();
    final green = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded, color: green, size: 14),
          const SizedBox(width: 3),
          Text(
            '$streak',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: green,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  int _computeStreak() {
    if (entries.isEmpty) return 0;
    final dates = entries.map((e) => e.dateIso).toSet();
    final now = DateTime.now();
    var check = DateTime(now.year, now.month, now.day);
    int streak = 0;
    while (true) {
      final iso =
          '${check.year.toString().padLeft(4, '0')}-'
          '${check.month.toString().padLeft(2, '0')}-'
          '${check.day.toString().padLeft(2, '0')}';
      if (!dates.contains(iso)) break;
      streak++;
      check = check.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

// ─── KPI-Дневник карточка ────────────────────────────────────────────────────

class _KpiDiaryCard extends StatelessWidget {
  const _KpiDiaryCard({
    required this.skills,
    required this.goals,
    required this.entries,
    required this.streaks,
    required this.profile,
    required this.safe,
  });

  final List<KpiSkill> skills;
  final List<KpiGoal> goals;
  final List<KpiEntry> entries;
  final List<KpiStreak> streaks;
  final UserProfile profile;
  final SafeProvider safe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final companionId = profile.companionId;
    final name = CompanionCopy.firstName(companionId);
    final athleteName = context.read<FamilyProvider>().family?.athleteDisplayName ?? 'Чемп';

    final activeSkills = skills;
    final hasActive = activeSkills.isNotEmpty;

    if (!hasActive) {
      return _KpiCardInactive(
        profile: profile,
        green: green,
        companionId: companionId,
        name: name,
      );
    }

    if (profile.isAthlete) {
      return _KpiCardAthlete(
        skills: activeSkills,
        goals: goals,
        entries: entries,
        streaks: streaks,
        green: green,
        profile: profile,
        safe: safe,
        companionId: companionId,
        name: name,
      );
    }

    return _KpiCardRegulator(
      skills: activeSkills,
      goals: goals,
      entries: entries,
      streaks: streaks,
      green: green,
      profile: profile,
      safe: safe,
      companionId: companionId,
      name: name,
      athleteName: athleteName,
    );
  }
}

// ─── KPI: Не активировано ────────────────────────────────────────────────────

class _KpiCardInactive extends StatelessWidget {
  const _KpiCardInactive({
    required this.profile,
    required this.green,
    required this.companionId,
    required this.name,
  });

  final UserProfile profile;
  final Color green;
  final String companionId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            icon: Icons.show_chart_rounded,
            title: 'KPI-Дневник',
            subtitle: 'Отслеживай прогресс навыков',
            green: green,
          ),
          const SizedBox(height: 16),
          _CompanionLine(
            companionId: companionId,
            name: name,
            message: profile.isRegulator
                ? 'Выбери навык и поставь цель — чемп начнёт фиксировать свой прогресс после каждой тренировки.'
                : 'Жди — как только родитель настроит KPI-Дневник, ты начнёшь видеть свой настоящий прогресс.',
            green: green,
            theme: theme,
          ),
          if (profile.isRegulator) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: const Color(0xFF080D2A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => showKpiSetupSheet(context: context),
                child: Text(
                  'Настроить KPI-Дневник',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF080D2A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── KPI: Атлет ──────────────────────────────────────────────────────────────

class _KpiCardAthlete extends StatelessWidget {
  const _KpiCardAthlete({
    required this.skills,
    required this.goals,
    required this.entries,
    required this.streaks,
    required this.green,
    required this.profile,
    required this.safe,
    required this.companionId,
    required this.name,
  });

  final List<KpiSkill> skills;
  final List<KpiGoal> goals;
  final List<KpiEntry> entries;
  final List<KpiStreak> streaks;
  final Color green;
  final UserProfile profile;
  final SafeProvider safe;
  final String companionId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstSkill = skills.first;
    final firstGoal = goals.firstWhere(
      (g) => g.skillId == firstSkill.id && g.isActive,
      orElse: () => goals.firstWhere((g) => g.skillId == firstSkill.id),
    );
    final firstStreak = streaks
        .where((s) => s.skillId == firstSkill.id)
        .firstOrNull;
    final streakCount = firstStreak?.currentCount ?? 0;
    final recentEntries = entries
        .where((e) => e.skillId == firstSkill.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final last2 = recentEntries.take(2).toList();

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KpiDiaryScreen(
            safe: safe,
            profile: profile,
          ),
        ),
      ),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              icon: Icons.show_chart_rounded,
              title: 'KPI-Дневник',
              subtitle: 'Твой прогресс навыков',
              green: green,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (streakCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              color: green, size: 14),
                          const SizedBox(width: 3),
                          Text(
                            '$streakCount/${firstGoal.streakLength}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.25), size: 18),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _CompanionLine(
              companionId: companionId,
              name: name,
              message: streakCount > 0
                  ? '🔥 $streakCount из ${firstGoal.streakLength} к награде! Цель: ${_fmtTarget(firstGoal.targetValue)} ${firstSkill.unit}'
                  : 'Фиксируй результат после каждой тренировки. Цель: ${_fmtTarget(firstGoal.targetValue)} ${firstSkill.unit}',
              green: green,
              theme: theme,
            ),
            if (last2.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...last2.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        e.achievedGoal
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: e.achievedGoal ? green : Colors.grey,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_formatDate(e.createdAt)}: ${_fmtVal(e.value)} ${firstSkill.unit}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _fmtTarget(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  static String _fmtVal(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  static String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return 'Сегодня';
    if (diff == 1) return 'Вчера';
    return '${dt.day}.${dt.month.toString().padLeft(2, '0')}';
  }
}

// ─── KPI: Регулятор ───────────────────────────────────────────────────────────

class _KpiCardRegulator extends StatelessWidget {
  const _KpiCardRegulator({
    required this.skills,
    required this.goals,
    required this.entries,
    required this.streaks,
    required this.green,
    required this.profile,
    required this.safe,
    required this.companionId,
    required this.name,
    required this.athleteName,
  });

  final List<KpiSkill> skills;
  final List<KpiGoal> goals;
  final List<KpiEntry> entries;
  final List<KpiStreak> streaks;
  final Color green;
  final UserProfile profile;
  final SafeProvider safe;
  final String companionId;
  final String name;
  final String athleteName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstSkill = skills.first;
    final firstStreak = streaks
        .where((s) => s.skillId == firstSkill.id)
        .firstOrNull;
    final streakCount = firstStreak?.currentCount ?? 0;
    final lastEntry = entries
        .where((e) => e.skillId == firstSkill.id)
        .fold<KpiEntry?>(
          null,
          (prev, e) =>
              prev == null || e.createdAt.isAfter(prev.createdAt) ? e : prev,
        );
    final firstGoal = goals
        .where((g) => g.skillId == firstSkill.id && g.isActive)
        .firstOrNull;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KpiDiaryParentScreen(
            safe: safe,
            profile: profile,
          ),
        ),
      ),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              icon: Icons.show_chart_rounded,
              title: 'KPI-Дневник',
              subtitle: lastEntry != null
                  ? 'Последняя запись: ${_formatDate(lastEntry.createdAt)}'
                  : 'Ещё нет записей',
              subtitleColor: lastEntry != null
                  ? green.withValues(alpha: 0.8)
                  : Colors.white.withValues(alpha: 0.4),
              green: green,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (streakCount > 0 && firstGoal != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              color: green, size: 14),
                          const SizedBox(width: 3),
                          Text(
                            '$streakCount/${firstGoal.streakLength}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.25), size: 18),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _CompanionLine(
              companionId: companionId,
              name: name,
              message: lastEntry != null
                  ? '$athleteName фиксирует прогресс — смотри данные внутри.'
                  : '$athleteName ещё не вводил данные. Первая запись появится после тренировки.',
              green: green,
              theme: theme,
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    return '${dt.day}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }
}

// ─── Shared mini widgets ────────────────────────────────────────────────────

class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.awesomeness,
    required this.dreams,
    required this.nonsense,
  });

  final int awesomeness;
  final int dreams;
  final int nonsense;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            if (awesomeness > 0)
              Flexible(
                flex: awesomeness,
                child: Container(
                  height: 8,
                  color: const Color(0xFF16FF76).withValues(alpha: 0.75),
                ),
              ),
            if (dreams > 0)
              Flexible(
                flex: dreams,
                child: Container(
                  height: 8,
                  color: const Color(0xFF60A5FA).withValues(alpha: 0.75),
                ),
              ),
            if (nonsense > 0)
              Flexible(
                flex: nonsense,
                child: Container(
                  height: 8,
                  color: const Color(0xFFFC4848).withValues(alpha: 0.75),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

