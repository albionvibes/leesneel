import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../companion_copy.dart';
import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';
import 'detector_fill_sheet.dart';
import 'detector_setup_sheet.dart';
import 'detector_stats_sheet.dart';

/// Детальный экран упражнения «Монеты Внимания».
/// Открывается по тапу на карточку в ExercisesTab.
class DetectorDetailScreen extends StatelessWidget {
  const DetectorDetailScreen({
    super.key,
    required this.config,
    required this.safe,
    required this.profile,
    this.athleteName,
  });

  final AttentionConfig config;
  final SafeProvider safe;
  final UserProfile profile;
  /// Имя атлета — используется в сообщениях регулятора.
  final String? athleteName;

  void _showCommentDialog(
    BuildContext context,
    String dateIso,
    ThemeData theme,
    Color green,
  ) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0D1016),
        title: Text(
          'Комментарий для атлета',
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 120,
          maxLines: 3,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.9),
          ),
          decoration: InputDecoration(
            hintText: 'Вижу много Крутости — горжусь!',
            hintStyle: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.35),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Отмена',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await safe.addAttentionParentComment(dateIso, controller.text);
            },
            child: Text('Отправить', style: TextStyle(color: green)),
          ),
        ],
      ),
    );
  }

  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final companionId = profile.companionId;
    final name = CompanionCopy.firstName(companionId);

    // Реактивно читаем entries из safe (ChangeNotifier)
    final entries = safe.data.attentionEntries;
    final todayEntry =
        entries.where((e) => e.dateIso == _todayIso()).firstOrNull;
    final alreadyFilled = todayEntry != null;

    final companionMessage = profile.isAthlete
        ? (alreadyFilled
            ? 'Отлично, чемп! Вот куда ушёл твой день. '
                'Смотри на распределение — это и есть твоя реальность.'
            : 'У каждого из нас только 10 монет Внимания в сутки. '
                'Великие Чемпы тратят их в Магазине Крутости и Магазине Мечтаний. '
                'Остальных я часто вижу в Магазине Фигни!')
        : (alreadyFilled
            ? '${athleteName ?? "Чемп"} уже заполнил детектор сегодня. '
                'Смотри как распределилось внимание.'
            : 'Сегодня данных ещё нет. Но я схожу к чемпу, чтобы напомнить.');

    return ListenableBuilder(
      listenable: safe,
      builder: (context, _) {
        final freshEntries = safe.data.attentionEntries;
        final freshToday =
            freshEntries.where((e) => e.dateIso == _todayIso()).firstOrNull;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white.withValues(alpha: 0.8), size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Монеты Внимания',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              if (profile.isRegulator)
                TextButton(
                  onPressed: () => showDetectorSetupSheet(
                    context: context,
                    existingConfig: config,
                    safeProvider: safe,
                    companionIdOverride: companionId,
                  ),
                  child: Text(
                    'Настройки',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: green.withValues(alpha: 0.8),
                    ),
                  ),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Компаньон
                _CompanionBubble(
                  companionId: companionId,
                  name: name,
                  message: companionMessage,
                  green: green,
                  theme: theme,
                ),
                const SizedBox(height: 20),

                // Стрик
                _StreakSection(
                  entries: freshEntries,
                  streakLength: config.streakLength,
                  green: green,
                  theme: theme,
                ),
                const SizedBox(height: 20),

                // Сегодня
                if (freshToday != null) ...[
                  Text(
                    'Сегодня',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _AttentionRow(entry: freshToday),
                  const SizedBox(height: 20),
                ] else if (profile.isAthlete) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: const Color(0xFF080D2A),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () => showDetectorFillSheet(
                        context: context,
                        config: config,
                        safeProvider: safe,
                        companionIdOverride: companionId,
                      ),
                      child: Text(
                        'Записать день · +${config.dailyNc} NC',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: const Color(0xFF080D2A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else ...[
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Icon(Icons.hourglass_empty_rounded,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.4)),
                        const SizedBox(width: 10),
                        Text(
                          'Атлет ещё не заполнил детектор сегодня',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Кнопка статистики — открывает детальный stats sheet
                if (freshEntries.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => showDetectorStatsSheet(
                      context: context,
                      entries: freshEntries,
                    ),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            color: green,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Статистика и аналитика',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white.withValues(alpha: 0.35),
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // История
                if (freshEntries.isNotEmpty) ...[
                  Text(
                    'История',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _WeekDots(
                    entries: freshEntries,
                    streakLength: config.streakLength,
                    green: green,
                    theme: theme,
                  ),
                  const SizedBox(height: 12),
                  ...freshEntries.take(14).map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _HistoryCard(
                            entry: e,
                            theme: theme,
                            isRegulator: profile.isRegulator,
                            onAddComment: profile.isRegulator
                                ? () => _showCommentDialog(
                                      context,
                                      e.dateIso,
                                      theme,
                                      green,
                                    )
                                : null,
                          ),
                        ),
                      ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Компаньон ────────────────────────────────────────────────────────────────

class _CompanionBubble extends StatelessWidget {
  const _CompanionBubble({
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
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              _asset(companionId),
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Center(
                    child: Text('🦊', style: TextStyle(fontSize: 22))),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Стрик ────────────────────────────────────────────────────────────────────

class _StreakSection extends StatelessWidget {
  const _StreakSection({
    required this.entries,
    required this.streakLength,
    required this.green,
    required this.theme,
  });

  final List<AttentionEntry> entries;
  final int streakLength;
  final Color green;
  final ThemeData theme;

  int get _streak {
    if (entries.isEmpty) return 0;
    final dates = entries.map((e) => e.dateIso).toSet();
    final now = DateTime.now();
    var check = DateTime(now.year, now.month, now.day);
    int s = 0;
    while (true) {
      final iso =
          '${check.year.toString().padLeft(4, '0')}-'
          '${check.month.toString().padLeft(2, '0')}-'
          '${check.day.toString().padLeft(2, '0')}';
      if (!dates.contains(iso)) break;
      s++;
      check = check.subtract(const Duration(days: 1));
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final streak = _streak;
    final progress = (streak % streakLength) / streakLength;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Круговой прогресс стрика
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(56, 56),
                  painter: _CircleProgressPainter(
                    progress: streak == 0 ? 0 : (streak % streakLength == 0 ? 1.0 : progress),
                    color: green,
                  ),
                ),
                Icon(
                  Icons.local_fire_department_rounded,
                  color: streak > 0 ? green : Colors.white.withValues(alpha: 0.3),
                  size: 24,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streak == 0
                      ? 'Начни свой стрик сегодня'
                      : '$streak ${_daysLabel(streak)} подряд',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  streak == 0
                      ? 'Запиши первый день и начни серию'
                      : 'До бонуса ${streakLength - (streak % streakLength)} ${_daysLabel(streakLength - (streak % streakLength))}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$streak/$streakLength',
            style: theme.textTheme.labelLarge?.copyWith(
              color: green.withValues(alpha: 0.7),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  static String _daysLabel(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'день';
    if (mod10 >= 2 && mod10 <= 4 && !(mod100 >= 12 && mod100 <= 14)) return 'дня';
    return 'дней';
  }
}

class _CircleProgressPainter extends CustomPainter {
  const _CircleProgressPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        progress * 2 * math.pi,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_CircleProgressPainter old) => old.progress != progress;
}

// ─── Сегодняшнее распределение ───────────────────────────────────────────────

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.entry});
  final AttentionEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _Bucket(
          label: 'Крутость',
          value: entry.awesomenessCoins,
          color: const Color(0xFF16FF76),
          theme: theme,
        ),
        const SizedBox(width: 8),
        _Bucket(
          label: 'Мечты',
          value: entry.dreamsCoins,
          color: const Color(0xFF60A5FA),
          theme: theme,
        ),
        const SizedBox(width: 8),
        _Bucket(
          label: 'Фигня',
          value: entry.nonsenseCoins,
          color: const Color(0xFFFC4848),
          theme: theme,
        ),
      ],
    );
  }
}

class _Bucket extends StatelessWidget {
  const _Bucket({
    required this.label,
    required this.value,
    required this.color,
    required this.theme,
  });
  final String label;
  final int value;
  final Color color;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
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

// ─── Аналитика за период ─────────────────────────────────────────────────────

class _PeriodStats extends StatefulWidget {
  const _PeriodStats({
    required this.entries,
    required this.theme,
    required this.green,
  });
  final List<AttentionEntry> entries;
  final ThemeData theme;
  final Color green;

  @override
  State<_PeriodStats> createState() => _PeriodStatsState();
}

class _PeriodStatsState extends State<_PeriodStats> {
  // -1 = сегодня, -2 = вчера, 7/30 = диапазон дней, null = всё время
  int? _days = -1;

  static String _isoOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  List<AttentionEntry> get _filtered {
    final now = DateTime.now();
    if (_days == null) return widget.entries;
    if (_days == -1) {
      final iso = _isoOf(now);
      return widget.entries.where((e) => e.dateIso == iso).toList();
    }
    if (_days == -2) {
      final iso = _isoOf(now.subtract(const Duration(days: 1)));
      return widget.entries.where((e) => e.dateIso == iso).toList();
    }
    final cutoff = now.subtract(Duration(days: _days!));
    return widget.entries.where((e) {
      final d = DateTime.tryParse(e.dateIso);
      return d != null && !d.isBefore(cutoff);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final green = widget.green;
    final filtered = _filtered;

    int totalA = 0, totalD = 0, totalN = 0;
    for (final e in filtered) {
      totalA += e.awesomenessCoins;
      totalD += e.dreamsCoins;
      totalN += e.nonsenseCoins;
    }
    final total = totalA + totalD + totalN;
    String pct(int v) => total == 0 ? '0%' : '${(v / total * 100).round()}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Аналитика',
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            // Чипы периода
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                _PeriodChip(label: 'Сег', active: _days == -1, green: green,
                    onTap: () => setState(() => _days = -1)),
                _PeriodChip(label: 'Вчера', active: _days == -2, green: green,
                    onTap: () => setState(() => _days = -2)),
                _PeriodChip(label: '7д', active: _days == 7, green: green,
                    onTap: () => setState(() => _days = 7)),
                _PeriodChip(label: '30д', active: _days == 30, green: green,
                    onTap: () => setState(() => _days = 30)),
                _PeriodChip(label: 'Всё', active: _days == null, green: green,
                    onTap: () => setState(() => _days = null)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (total == 0)
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                'Нет чекинов за этот период',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ),
          )
        else
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CustomPaint(
                    painter: _PiePainter(
                      awesomeness: totalA,
                      dreams: totalD,
                      nonsense: totalN,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatRow(label: 'Крутость', value: pct(totalA),
                          color: const Color(0xFF16FF76), theme: theme),
                      const SizedBox(height: 8),
                      _StatRow(label: 'Мечты', value: pct(totalD),
                          color: const Color(0xFF60A5FA), theme: theme),
                      const SizedBox(height: 8),
                      _StatRow(
                          label: 'Фигня',
                          value: pct(totalN),
                          color: const Color(0xFFFC4848),
                          theme: theme),
                      const SizedBox(height: 8),
                      Text(
                        '${filtered.length} чекин${_checkLabel(filtered.length)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _checkLabel(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return '';
    if (mod10 >= 2 && mod10 <= 4 && !(mod100 >= 12 && mod100 <= 14)) return 'а';
    return 'ов';
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.active,
    required this.green,
    required this.onTap,
  });
  final String label;
  final bool active;
  final Color green;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? green.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active
                ? green.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: active ? green : Colors.white.withValues(alpha: 0.4),
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
    required this.theme,
  });
  final String label;
  final String value;
  final Color color;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PiePainter extends CustomPainter {
  const _PiePainter({
    required this.awesomeness,
    required this.dreams,
    required this.nonsense,
  });
  final int awesomeness;
  final int dreams;
  final int nonsense;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final total = (awesomeness + dreams + nonsense).toDouble();
    if (total == 0) return;

    final sectors = [
      (awesomeness / total, const Color(0xFF16FF76)),
      (dreams / total, const Color(0xFF60A5FA)),
      (nonsense / total, const Color(0xFFFC4848)),
    ];

    double startAngle = -math.pi / 2;
    for (final (fraction, color) in sectors) {
      if (fraction == 0) continue;
      final sweep = fraction * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        Paint()
          ..color = const Color(0xFF0F1642)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      startAngle += sweep;
    }
    canvas.drawCircle(center, radius * 0.52,
        Paint()..color = const Color(0xFF0F1642));
  }

  @override
  bool shouldRepaint(_PiePainter old) =>
      old.awesomeness != awesomeness ||
      old.dreams != dreams ||
      old.nonsense != nonsense;
}

// ─── 7-дневные точки ─────────────────────────────────────────────────────────

class _WeekDots extends StatelessWidget {
  const _WeekDots({
    required this.entries,
    required this.streakLength,
    required this.green,
    required this.theme,
  });
  final List<AttentionEntry> entries;
  final int streakLength;
  final Color green;
  final ThemeData theme;

  static const _labels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  @override
  Widget build(BuildContext context) {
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
          final weekDay = (day.weekday - 1) % 7;

          return Column(
            children: [
              Container(
                width: 34,
                height: 34,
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
                    ? Icon(Icons.check_rounded, color: green, size: 16)
                    : null,
              ),
              const SizedBox(height: 4),
              Text(
                _labels[weekDay],
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isToday
                      ? Colors.white.withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.4),
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ─── Карточка истории ─────────────────────────────────────────────────────────

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.theme,
    this.isRegulator = false,
    this.onAddComment,
  });
  final AttentionEntry entry;
  final ThemeData theme;
  final bool isRegulator;
  final VoidCallback? onAddComment;

  @override
  Widget build(BuildContext context) {
    final hasComment = entry.parentComment?.isNotEmpty == true;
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
              _MiniNum(value: entry.awesomenessCoins,
                  color: const Color(0xFF16FF76), theme: theme),
              const SizedBox(width: 6),
              _MiniNum(value: entry.dreamsCoins,
                  color: const Color(0xFF60A5FA), theme: theme),
              const SizedBox(width: 6),
              _MiniNum(
                  value: entry.nonsenseCoins,
                  color: const Color(0xFFFC4848),
                  theme: theme),
              if (isRegulator && !hasComment && onAddComment != null) ...[
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: onAddComment,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ],
          ),
          if (hasComment) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💬 ', style: const TextStyle(fontSize: 12)),
                Expanded(
                  child: Text(
                    entry.parentComment!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.65),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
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
    return '$day ${month >= 1 && month <= 12 ? months[month] : '?'}';
  }
}

class _MiniNum extends StatelessWidget {
  const _MiniNum({required this.value, required this.color, required this.theme});
  final int value;
  final Color color;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$value',
      style: theme.textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
