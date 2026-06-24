import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/glass_card.dart';

/// Открывает шит заполнения Детектора транзакций (только для атлета).
Future<void> showDetectorFillSheet({
  required BuildContext context,
  required AttentionConfig config,
}) {
  // SafeProvider и UserProvider захватываются до открытия модала — внутри
  // нового маршрута они недоступны через context.read (вне дерева AuthenticatedShell).
  final safe = context.read<SafeProvider>();
  final companionId =
      context.read<UserProvider>().profile?.companionId ?? 'neil';

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DetectorFillSheet(
      config: config,
      safe: safe,
      companionId: companionId,
    ),
  );
}

class _DetectorFillSheet extends StatefulWidget {
  const _DetectorFillSheet({
    required this.config,
    required this.safe,
    required this.companionId,
  });

  final AttentionConfig config;
  final SafeProvider safe;
  final String companionId;

  @override
  State<_DetectorFillSheet> createState() => _DetectorFillSheetState();
}

class _DetectorFillSheetState extends State<_DetectorFillSheet> {
  int _awesomeness = 4;
  int _dreams = 3;
  int _nonsense = 3;

  bool _submitting = false;
  int? _earnedNc;

  int get _total => _awesomeness + _dreams + _nonsense;
  int get _remaining => 10 - _total;
  bool get _canSubmit => _total == 10 && !_submitting && _earnedNc == null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    final nonsenseTint = _nonsense >= 5
        ? const Color(0xFFFC4848).withValues(alpha: 0.08)
        : Colors.transparent;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: Color.alphaBlend(nonsenseTint, const Color(0xFF0F1642)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: _earnedNc != null
            ? _buildResult(theme, green)
            : _buildForm(context, theme, green, scrollCtrl),
      ),
    );
  }

  // ─── Форма распределения ─────────────────────────────────────────────────

  Widget _buildForm(
    BuildContext context,
    ThemeData theme,
    Color green,
    ScrollController scrollCtrl,
  ) {
    final companionName = CompanionCopy.firstName(widget.companionId);
    final isNilli = widget.companionId == 'nilli';
    final headerMessage = isNilli
        ? 'Давай честно — куда ушли твои 10 Монет Внимания сегодня?'
        : 'Чемп, куда ушли твои 10 Монет Внимания сегодня? Давай честно';

    return SingleChildScrollView(
      controller: scrollCtrl,
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ручка
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Лис Нил / Нилли — header
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    isNilli
                        ? 'assets/img/companion_nilli.jpg'
                        : 'assets/img/companion_neil.jpg',
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('🦊',
                          style: TextStyle(fontSize: 22),
                          textAlign: TextAlign.center),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        companionName,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        headerMessage,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Счётчик оставшихся монет
          _RemainingBudget(remaining: _remaining, total: _total),
          const SizedBox(height: 20),

          // Крутость — затемняется при фигне >= 5
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: _nonsense >= 5 ? 0.4 : 1.0,
            child: _BucketCounter(
              emoji: '🏆',
              label: 'Магазин крутости',
              subtitle: 'Тренировка · Разбор игры · Разговор с тренером',
              value: _awesomeness,
              color: const Color(0xFF16FF76),
              canIncrement: _remaining > 0,
              canDecrement: _awesomeness > 0,
              onIncrement: () => setState(() => _awesomeness++),
              onDecrement: () => setState(() => _awesomeness--),
            ),
          ),
          const SizedBox(height: 12),

          // Мечты — затемняется при фигне >= 5
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: _nonsense >= 5 ? 0.4 : 1.0,
            child: _BucketCounter(
              emoji: '🌟',
              label: 'Магазин мечтаний',
              subtitle: 'Учёба · Чтение · Что-то полезное',
              value: _dreams,
              color: const Color(0xFF60A5FA),
              canIncrement: _remaining > 0,
              canDecrement: _dreams > 0,
              onIncrement: () => setState(() => _dreams++),
              onDecrement: () => setState(() => _dreams--),
            ),
          ),
          const SizedBox(height: 12),

          // Фигня
          _BucketCounter(
            emoji: '🗑',
            label: 'Магазин фигни',
            subtitle: 'Соцсети · Стримы · Игры · Безделье',
            value: _nonsense,
            color: _nonsense >= 5
                ? const Color(0xFFFC4848)
                : Colors.white.withValues(alpha: 0.6),
            canIncrement: _remaining > 0,
            canDecrement: _nonsense > 0,
            onIncrement: () => setState(() => _nonsense++),
            onDecrement: () => setState(() => _nonsense--),
            warningActive: _nonsense >= 5,
          ),

          if (_nonsense >= 5) ...[
            const SizedBox(height: 14),
            _NonsenseWarning(companionName: companionName),
          ],

          const SizedBox(height: 32),

          // Кнопка: записать
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _canSubmit ? green : Colors.white.withValues(alpha: 0.1),
                foregroundColor: const Color(0xFF080D2A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _canSubmit ? _submit : null,
              child: _submitting
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: const Color(0xFF080D2A),
                      ),
                    )
                  : Text(
                      _total < 10
                          ? 'Осталось распределить: $_remaining'
                          : 'Записать · +${widget.config.dailyNc} NC',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: _canSubmit
                            ? const Color(0xFF080D2A)
                            : Colors.white.withValues(alpha: 0.35),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Экран результата ─────────────────────────────────────────────────────

  Widget _buildResult(ThemeData theme, Color green) {
    final earned = _earnedNc!;
    final streak = widget.safe.currentAttentionStreak();
    final config = widget.config;
    final isStreakComplete = streak > 0 && streak % config.streakLength == 0;
    final companionName = CompanionCopy.firstName(widget.companionId);
    final isNilli = widget.companionId == 'nilli';

    final neilMessage = isNilli
        ? 'Честно посмотрела на себя — это уже сила. +$earned NC. 🔥 День $streak из ${config.streakLength}'
        : 'Честно посмотрел на себя — это уже сила. +$earned NC. 🔥 День $streak из ${config.streakLength}';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Иконка итога
          Icon(
            isStreakComplete
                ? Icons.emoji_events_rounded
                : Icons.check_circle_outline_rounded,
            size: 56,
            color: green,
          ),
          const SizedBox(height: 16),
          Text(
            isStreakComplete ? 'Стрик ${config.streakLength} дней!' : 'Чекин записан',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Круговая диаграмма
          SizedBox(
            width: 180,
            height: 180,
            child: CustomPaint(
              painter: _AttentionPiePainter(
                awesomeness: _awesomeness,
                dreams: _dreams,
                nonsense: _nonsense,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Легенда
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PieLegendItem(
                  color: const Color(0xFF16FF76),
                  label: 'Крутость',
                  value: _awesomeness),
              const SizedBox(width: 16),
              _PieLegendItem(
                  color: const Color(0xFF60A5FA),
                  label: 'Мечты',
                  value: _dreams),
              const SizedBox(width: 16),
              _PieLegendItem(
                  color: _nonsense >= 5
                      ? const Color(0xFFFC4848)
                      : Colors.white.withValues(alpha: 0.4),
                  label: 'Фигня',
                  value: _nonsense),
            ],
          ),
          const SizedBox(height: 24),

          // Лис Нил — сообщение
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🦊', style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        companionName,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isStreakComplete
                            ? '${config.streakLength} дней осознанности подряд! Бонус +${config.streakRewardNc} NC. Реальный Тигр в деле 🔥'
                            : neilMessage,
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
          ),
          const SizedBox(height: 32),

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
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Готово',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF080D2A),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Логика сабмита ───────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (_total != 10) return;
    setState(() => _submitting = true);
    try {
      final earned = await widget.safe.submitAttentionEntry(
        awesomeness: _awesomeness,
        dreams: _dreams,
        nonsense: _nonsense,
        companionId: widget.companionId,
      );
      if (!mounted) return;
      setState(() {
        _earnedNc = earned ?? widget.config.dailyNc;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

// ─── Вспомогательные виджеты ────────────────────────────────────────────────

class _RemainingBudget extends StatelessWidget {
  const _RemainingBudget({required this.remaining, required this.total});

  final int remaining;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final isDone = remaining == 0;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : Icons.generating_tokens_rounded,
            color: isDone ? green : Colors.white.withValues(alpha: 0.5),
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            isDone
                ? 'Все 10 монет распределены'
                : 'Осталось распределить: $remaining из 10',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDone ? green : Colors.white.withValues(alpha: 0.7),
              fontWeight: isDone ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _BucketCounter extends StatelessWidget {
  const _BucketCounter({
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.color,
    required this.canIncrement,
    required this.canDecrement,
    required this.onIncrement,
    required this.onDecrement,
    this.warningActive = false,
  });

  final String emoji;
  final String label;
  final String subtitle;
  final int value;
  final Color color;
  final bool canIncrement;
  final bool canDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool warningActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      border: warningActive
          ? Border.all(color: const Color(0xFFFC4848).withValues(alpha: 0.4))
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              _CounterBtn(
                icon: Icons.remove_rounded,
                onTap: canDecrement ? onDecrement : null,
                color: color,
              ),
              SizedBox(
                width: 40,
                child: Center(
                  child: Text(
                    '$value',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              _CounterBtn(
                icon: Icons.add_rounded,
                onTap: canIncrement ? onIncrement : null,
                color: color,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CounterBtn extends StatelessWidget {
  const _CounterBtn({
    required this.icon,
    required this.onTap,
    required this.color,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: enabled ? color : Colors.white.withValues(alpha: 0.2),
          size: 18,
        ),
      ),
    );
  }
}

class _NonsenseWarning extends StatelessWidget {
  const _NonsenseWarning({required this.companionName});

  final String companionName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFC4848).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFFC4848).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🦊', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$companionName: Пока ты смотришь в фигню — крутость и мечтания тебя не видят. Мы платим только туда, куда смотрим.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFFFC4848).withValues(alpha: 0.9),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PieLegendItem extends StatelessWidget {
  const _PieLegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              '$value',
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

class _AttentionPiePainter extends CustomPainter {
  const _AttentionPiePainter({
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
    final radius = math.min(size.width, size.height) / 2 - 8;
    final total = (awesomeness + dreams + nonsense).toDouble();
    if (total == 0) return;

    final sectors = [
      (awesomeness / total, const Color(0xFF16FF76)),
      (dreams / total, const Color(0xFF60A5FA)),
      (nonsense / total,
          nonsense >= 5 ? const Color(0xFFFC4848) : const Color(0x66FFFFFF)),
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
      // Разделитель между секторами
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        Paint()
          ..color = const Color(0xFF0F1642)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      startAngle += sweep;
    }

    // Внутренний круг (donut-эффект)
    canvas.drawCircle(
      center,
      radius * 0.55,
      Paint()..color = const Color(0xFF0F1642),
    );
  }

  @override
  bool shouldRepaint(_AttentionPiePainter old) =>
      old.awesomeness != awesomeness ||
      old.dreams != dreams ||
      old.nonsense != nonsense;
}
