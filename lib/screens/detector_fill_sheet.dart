import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/glass_card.dart';

/// Открывает шит заполнения Детектора транзакций (только для атлета).
Future<void> showDetectorFillSheet({
  required BuildContext context,
  required AttentionConfig config,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DetectorFillSheet(config: config),
  );
}

class _DetectorFillSheet extends StatefulWidget {
  const _DetectorFillSheet({required this.config});

  final AttentionConfig config;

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

    // Красный оттенок поверх шита когда фигни >= 5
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
            ? _buildResult(context, theme, green)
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
          const SizedBox(height: 24),

          Text(
            'Детектор транзакций',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Куда реально ушло твоё внимание сегодня?\nРаспредели 10 монет между тремя корзинами.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.55),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),

          // Счётчик оставшихся монет
          _RemainingBudget(remaining: _remaining, total: _total),
          const SizedBox(height: 24),

          // Три корзины
          _BucketCounter(
            emoji: '💪',
            label: 'Крутость',
            subtitle: 'Спорт, усилия, достижения',
            value: _awesomeness,
            color: const Color(0xFF16FF76),
            canIncrement: _remaining > 0,
            canDecrement: _awesomeness > 0,
            onIncrement: () => setState(() => _awesomeness++),
            onDecrement: () => setState(() => _awesomeness--),
          ),
          const SizedBox(height: 12),
          _BucketCounter(
            emoji: '🌟',
            label: 'Мечты',
            subtitle: 'Цели, планы, вдохновение',
            value: _dreams,
            color: const Color(0xFF60A5FA),
            canIncrement: _remaining > 0,
            canDecrement: _dreams > 0,
            onIncrement: () => setState(() => _dreams++),
            onDecrement: () => setState(() => _dreams--),
          ),
          const SizedBox(height: 12),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: _nonsense >= 5 ? 0.85 : 1.0,
            child: _BucketCounter(
              emoji: '💤',
              label: 'Фигня',
              subtitle: 'Отвлечения, бесполезное время',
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
          ),

          if (_nonsense >= 5) ...[
            const SizedBox(height: 14),
            _NonsenseWarning(),
          ],

          const SizedBox(height: 32),

          // Кнопка: записать
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _canSubmit ? green : Colors.white.withValues(alpha: 0.1),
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

  Widget _buildResult(BuildContext context, ThemeData theme, Color green) {
    final earned = _earnedNc!;
    final safe = context.read<SafeProvider>();
    final streak = safe.currentAttentionStreak();
    final config = widget.config;
    final isStreakComplete = streak > 0 && streak % config.streakLength == 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Icon(
            isStreakComplete
                ? Icons.emoji_events_rounded
                : Icons.check_circle_outline_rounded,
            size: 64,
            color: green,
          ),
          const SizedBox(height: 20),
          Text(
            isStreakComplete
                ? 'Стрик $streak дней!'
                : 'Чекин записан',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            isStreakComplete
                ? '+$earned NC начислено (включая бонус ${config.streakRewardNc} NC за стрик!)'
                : '+$earned NC добавлено в сейф',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: green.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          // Итоги распределения
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _ResultBucket(
                  label: 'Крутость',
                  value: _awesomeness,
                  color: const Color(0xFF16FF76),
                ),
                _ResultBucket(
                  label: 'Мечты',
                  value: _dreams,
                  color: const Color(0xFF60A5FA),
                ),
                _ResultBucket(
                  label: 'Фигня',
                  value: _nonsense,
                  color: _nonsense >= 5
                      ? const Color(0xFFFC4848)
                      : Colors.white.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
          if (!isStreakComplete) ...[
            const SizedBox(height: 16),
            Text(
              'Стрик: $streak/${config.streakLength} дней',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
          const SizedBox(height: 40),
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
    final user = context.read<UserProvider>();
    final companionId = user.profile?.companionId ?? 'neil';
    final safe = context.read<SafeProvider>();
    final earned = await safe.submitAttentionEntry(
      awesomeness: _awesomeness,
      dreams: _dreams,
      nonsense: _nonsense,
      companionId: companionId,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _earnedNc = earned ?? widget.config.dailyNc;
    });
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
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFC4848).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFFC4848).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFFC4848),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Больше половины внимания ушло на фигню. Реальный чемпион это замечает.',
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

class _ResultBucket extends StatelessWidget {
  const _ResultBucket({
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
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.55),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
