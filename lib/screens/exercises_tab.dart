import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';
import 'detector_setup_sheet.dart';
import 'detector_fill_sheet.dart';

/// Вкладка «Упражнения» — модули осознанности в стороне от основного NC-механизма.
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
            'Упражнения',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ежедневная прокачка осознанности',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 28),
          _DetectorCard(
            config: data.attentionConfig,
            entries: data.attentionEntries,
            profile: profile,
          ),
          if (data.attentionConfig != null &&
              data.attentionEntries.isNotEmpty) ...[
            const SizedBox(height: 24),
            _DetectorHistorySection(
              entries: data.attentionEntries,
              streakLength: data.attentionConfig!.streakLength,
              isRegulator: profile.isRegulator,
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Детектор транзакций ────────────────────────────────────────────────────

class _DetectorCard extends StatelessWidget {
  const _DetectorCard({
    required this.config,
    required this.entries,
    required this.profile,
  });

  final AttentionConfig? config;
  final List<AttentionEntry> entries;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    if (config == null) {
      return _DetectorCardInactive(profile: profile, green: green);
    }

    final todayIso = _todayIso();
    final todayEntry = entries.where((e) => e.dateIso == todayIso).firstOrNull;

    if (profile.isAthlete) {
      return _DetectorCardAthlete(
        config: config!,
        todayEntry: todayEntry,
        entries: entries,
        green: green,
      );
    }

    return _DetectorCardRegulator(
      config: config!,
      todayEntry: todayEntry,
      entries: entries,
      green: green,
    );
  }

  static String _todayIso() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

// ─── Состояние: не активирован ──────────────────────────────────────────────

class _DetectorCardInactive extends StatelessWidget {
  const _DetectorCardInactive({required this.profile, required this.green});

  final UserProfile profile;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.psychology_outlined, color: green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Детектор транзакций',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Куда уходит внимание каждый день?',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            profile.isRegulator
                ? 'Настройте упражнение: атлет будет распределять 10 монет внимания '
                    'между Крутостью, Мечтами и Фигнёй каждый вечер.'
                : 'Родитель ещё не активировал Детектор. '
                    'Как только настроит — здесь появится твой ежедневный чекин.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
              height: 1.4,
            ),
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
                onPressed: () => _openSetup(context),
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

  void _openSetup(BuildContext context) {
    showDetectorSetupSheet(context: context, existingConfig: null);
  }
}

// ─── Состояние: активирован — карточка атлета ───────────────────────────────

class _DetectorCardAthlete extends StatelessWidget {
  const _DetectorCardAthlete({
    required this.config,
    required this.todayEntry,
    required this.entries,
    required this.green,
  });

  final AttentionConfig config;
  final AttentionEntry? todayEntry;
  final List<AttentionEntry> entries;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alreadyFilled = todayEntry != null;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.psychology_outlined, color: green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Детектор транзакций',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alreadyFilled ? 'Чекин сегодня выполнен ✓' : 'Вечерний чекин',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: alreadyFilled
                            ? green.withValues(alpha: 0.8)
                            : Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              _StreakBadge(entries: entries, streakLength: config.streakLength),
            ],
          ),
          if (alreadyFilled) ...[
            const SizedBox(height: 16),
            _AttentionPieRow(entry: todayEntry!),
            if (todayEntry!.parentComment != null &&
                todayEntry!.parentComment!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ParentCommentBubble(comment: todayEntry!.parentComment!),
            ],
          ] else ...[
            const SizedBox(height: 16),
            Text(
              'Распредели 10 монет внимания. Куда реально ушёл твой день?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
                height: 1.4,
              ),
            ),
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
                onPressed: () => _openFill(context),
                child: Text(
                  'Заполнить детектор · +${config.dailyNc} NC',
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

  void _openFill(BuildContext context) {
    showDetectorFillSheet(context: context, config: config);
  }
}

// ─── Состояние: активирован — карточка регулятора ───────────────────────────

class _DetectorCardRegulator extends StatelessWidget {
  const _DetectorCardRegulator({
    required this.config,
    required this.todayEntry,
    required this.entries,
    required this.green,
  });

  final AttentionConfig config;
  final AttentionEntry? todayEntry;
  final List<AttentionEntry> entries;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.psychology_outlined, color: green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Детектор транзакций',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${config.dailyNc} NC · стрик ${config.streakLength} дней · '
                          'бонус ${config.streakRewardNc} NC',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              _StreakBadge(entries: entries, streakLength: config.streakLength),
            ],
          ),
          const SizedBox(height: 16),
          if (todayEntry != null) ...[
            Text(
              'Сегодняшний чекин',
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.55),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            _AttentionPieRow(entry: todayEntry!),
            const SizedBox(height: 12),
            _RegulatorCommentField(entry: todayEntry!),
          ] else ...[
            Text(
              'Атлет ещё не заполнил детектор сегодня.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => _openSettings(context),
            style: TextButton.styleFrom(
              foregroundColor: green.withValues(alpha: 0.8),
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Настройки Детектора',
              style: theme.textTheme.labelMedium?.copyWith(
                color: green.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSettings(BuildContext context) {
    showDetectorSetupSheet(context: context, existingConfig: config);
  }
}

// ─── Общие вспомогательные виджеты ──────────────────────────────────────────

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

class _AttentionPieRow extends StatelessWidget {
  const _AttentionPieRow({required this.entry});

  final AttentionEntry entry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Bucket(
          label: 'Крутость',
          coins: entry.awesomenessCoins,
          color: const Color(0xFF16FF76),
        ),
        const SizedBox(width: 8),
        _Bucket(
          label: 'Мечты',
          coins: entry.dreamsCoins,
          color: const Color(0xFF60A5FA),
        ),
        const SizedBox(width: 8),
        _Bucket(
          label: 'Фигня',
          coins: entry.nonsenseCoins,
          color: entry.nonsenseCoins >= 5
              ? const Color(0xFFFC4848)
              : Colors.white.withValues(alpha: 0.35),
        ),
      ].expand((w) => [w]).toList(),
    );
  }
}

class _Bucket extends StatelessWidget {
  const _Bucket({
    required this.label,
    required this.coins,
    required this.color,
  });

  final String label;
  final int coins;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$coins',
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentCommentBubble extends StatelessWidget {
  const _ParentCommentBubble({required this.comment});

  final String comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 16,
            color: Colors.white.withValues(alpha: 0.4),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              comment,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegulatorCommentField extends StatefulWidget {
  const _RegulatorCommentField({required this.entry});

  final AttentionEntry entry;

  @override
  State<_RegulatorCommentField> createState() => _RegulatorCommentFieldState();
}

class _RegulatorCommentFieldState extends State<_RegulatorCommentField> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.entry.parentComment ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Комментарий',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.55),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ctrl,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          maxLines: 3,
          minLines: 2,
          decoration: InputDecoration(
            hintText: 'Напиши атлету что думаешь об этом дне…',
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.35),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: green.withValues(alpha: 0.6)),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _ctrl.text.trim().isEmpty || _saving ? null : _save,
            style: TextButton.styleFrom(foregroundColor: green),
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: green,
                    ),
                  )
                : Text(
                    'Сохранить',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final safe = context.read<SafeProvider>();
    await safe.addAttentionParentComment(widget.entry.dateIso, _ctrl.text);
    if (mounted) setState(() => _saving = false);
  }
}

// ─── История Детектора ───────────────────────────────────────────────────────

class _DetectorHistorySection extends StatelessWidget {
  const _DetectorHistorySection({
    required this.entries,
    required this.streakLength,
    required this.isRegulator,
  });

  final List<AttentionEntry> entries;
  final int streakLength;
  final bool isRegulator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recent = entries.take(7).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'История',
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        _WeekDots(entries: entries, streakLength: streakLength),
        const SizedBox(height: 16),
        ...recent.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _HistoryEntryCard(entry: e, isRegulator: isRegulator),
          ),
        ),
      ],
    );
  }
}

// 7-дневная визуализация стрика
class _WeekDots extends StatelessWidget {
  const _WeekDots({required this.entries, required this.streakLength});

  final List<AttentionEntry> entries;
  final int streakLength;

  static const _dayLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final dates = entries.map((e) => e.dateIso).toSet();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(7, (i) {
          final day = today.subtract(Duration(days: 6 - i));
          final iso =
              '${day.year.toString().padLeft(4, '0')}-'
              '${day.month.toString().padLeft(2, '0')}-'
              '${day.day.toString().padLeft(2, '0')}';
          final filled = dates.contains(iso);
          final isToday = i == 6;
          final weekDay = (day.weekday - 1) % 7; // 0=Пн

          return Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? green.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.05),
                  border: Border.all(
                    color: filled
                        ? green.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.15),
                    width: isToday ? 2 : 1,
                  ),
                ),
                child: filled
                    ? Icon(
                        Icons.check_rounded,
                        color: green,
                        size: 16,
                      )
                    : null,
              ),
              const SizedBox(height: 4),
              Text(
                _dayLabels[weekDay],
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isToday
                      ? Colors.white.withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.4),
                  fontSize: 10,
                  fontWeight:
                      isToday ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// Карточка одной записи истории
class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({
    required this.entry,
    required this.isRegulator,
  });

  final AttentionEntry entry;
  final bool isRegulator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _formatDate(entry.dateIso),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              // Мини-пропорция цветом
              _MiniBar(
                awesomeness: entry.awesomenessCoins,
                dreams: entry.dreamsCoins,
                nonsense: entry.nonsenseCoins,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _MiniBucket(
                label: 'Крутость',
                value: entry.awesomenessCoins,
                color: const Color(0xFF16FF76),
              ),
              const SizedBox(width: 8),
              _MiniBucket(
                label: 'Мечты',
                value: entry.dreamsCoins,
                color: const Color(0xFF60A5FA),
              ),
              const SizedBox(width: 8),
              _MiniBucket(
                label: 'Фигня',
                value: entry.nonsenseCoins,
                color: entry.nonsenseCoins >= 5
                    ? const Color(0xFFFC4848)
                    : Colors.white.withValues(alpha: 0.4),
              ),
            ],
          ),
          if (entry.parentComment != null &&
              entry.parentComment!.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ParentCommentBubble(comment: entry.parentComment!),
          ],
          if (isRegulator) ...[
            const SizedBox(height: 10),
            _HistoryCommentField(entry: entry),
          ],
        ],
      ),
    );
  }

  static String _formatDate(String iso) {
    if (iso.length < 10) return iso;
    final parts = iso.split('-');
    if (parts.length != 3) return iso;
    final day = int.tryParse(parts[2]);
    final month = int.tryParse(parts[1]);
    if (day == null || month == null) return iso;
    const months = [
      '', 'янв', 'фев', 'мар', 'апр', 'май', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    final monthName = month >= 1 && month <= 12 ? months[month] : '?';
    return '$day $monthName';
  }
}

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
    return SizedBox(
      width: 60,
      height: 8,
      child: Row(
        children: [
          Flexible(
            flex: awesomeness,
            child: Container(
              height: 8,
              color: const Color(0xFF16FF76).withValues(alpha: 0.7),
            ),
          ),
          Flexible(
            flex: dreams,
            child: Container(
              height: 8,
              color: const Color(0xFF60A5FA).withValues(alpha: 0.7),
            ),
          ),
          Flexible(
            flex: nonsense,
            child: Container(
              height: 8,
              color: const Color(0xFFFC4848).withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBucket extends StatelessWidget {
  const _MiniBucket({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 9,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Поле для комментария в истории (регулятор)
class _HistoryCommentField extends StatefulWidget {
  const _HistoryCommentField({required this.entry});

  final AttentionEntry entry;

  @override
  State<_HistoryCommentField> createState() => _HistoryCommentFieldState();
}

class _HistoryCommentFieldState extends State<_HistoryCommentField> {
  bool _expanded = false;
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.entry.parentComment ?? '');
    _expanded = widget.entry.parentComment != null &&
        widget.entry.parentComment!.isNotEmpty;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    if (!_expanded) {
      return TextButton.icon(
        onPressed: () => setState(() => _expanded = true),
        icon: Icon(
          Icons.add_comment_outlined,
          size: 14,
          color: green.withValues(alpha: 0.6),
        ),
        label: Text(
          'Добавить комментарий',
          style: theme.textTheme.labelSmall?.copyWith(
            color: green.withValues(alpha: 0.6),
          ),
        ),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _ctrl,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white,
          ),
          maxLines: 2,
          minLines: 1,
          decoration: InputDecoration(
            hintText: 'Напиши атлету…',
            hintStyle: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.3),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: green.withValues(alpha: 0.5)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            isDense: true,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _ctrl.text.trim().isEmpty || _saving ? null : _save,
            style: TextButton.styleFrom(
              foregroundColor: green,
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _saving
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: green,
                    ),
                  )
                : Text(
                    'Сохранить',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final safe = context.read<SafeProvider>();
    await safe.addAttentionParentComment(widget.entry.dateIso, _ctrl.text);
    if (mounted) setState(() => _saving = false);
  }
}
