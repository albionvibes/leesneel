import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/glass_card.dart';

/// Открывает шит заполнения Детектора транзакций (только для атлета).
///
/// [safeProvider] и [companionIdOverride] передаются из контекстов (например,
/// DetectorDetailScreen), где провайдеры недоступны через context.read.
Future<void> showDetectorFillSheet({
  required BuildContext context,
  required AttentionConfig config,
  SafeProvider? safeProvider,
  String? companionIdOverride,
}) {
  final safe = safeProvider ?? context.read<SafeProvider>();
  final companionId =
      companionIdOverride ?? context.read<UserProvider>().profile?.companionId ?? 'neil';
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
  // Старт: все 10 монет в пуле, вёдра пустые
  int _awesomeness = 0;
  int _dreams = 0;
  int _nonsense = 0;

  bool _submitting = false;
  int? _earnedNc;

  int get _total => _awesomeness + _dreams + _nonsense;
  int get _remaining => 10 - _total;
  bool get _canSubmit => _total == 10 && !_submitting && _earnedNc == null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final screenHeight = MediaQuery.of(context).size.height;

    final bgColor = Color.alphaBlend(
      _nonsense >= 5
          ? const Color(0xFFFC4848).withValues(alpha: 0.08)
          : Colors.transparent,
      const Color(0xFF0F1642),
    );

    return Container(
      height: screenHeight * 0.92,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: _earnedNc != null
            ? _buildResult(context, theme, green)
            : _buildForm(context, theme, green),
      ),
    );
  }

  // ─── Форма заполнения ─────────────────────────────────────────────────────

  Widget _buildForm(BuildContext context, ThemeData theme, Color green) {
    final companionName = CompanionCopy.firstName(widget.companionId);
    final isNilli = widget.companionId == 'nilli';
    final headerMsg = isNilli
        ? 'Давай честно — куда ушли твои 10 Монет Внимания сегодня? Великие спортсменки знают свои паттерны.'
        : 'Чемп, куда ушли твои 10 Монет Внимания? Великие предприниматели знают куда уходит внимание — и ты теперь тоже.';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        children: [
          // Ручка
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Лис Нил — header
          _CompanionHeader(
            companionId: widget.companionId,
            companionName: companionName,
            isNilli: isNilli,
            message: headerMsg,
            green: green,
            theme: theme,
          ),
          const SizedBox(height: 14),

          // Пул монет — drag source
          _CoinPool(remaining: _remaining, theme: theme),
          const SizedBox(height: 14),

          // Вёдра — drag targets + +/− кнопки
          Expanded(
            child: Column(
              children: [
                // Крутость
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _nonsense >= 5 ? 0.4 : 1.0,
                  child: _BucketDragTarget(
                    canAccept: _remaining > 0,
                    onCoinDropped: () => setState(() => _awesomeness++),
                    child: _BucketRow(
                      emoji: '🏆',
                      label: 'Магазин крутости',
                      subtitle: 'Тренировка · Разбор игры · Разговор с тренером',
                      infoText: 'Всё что делает тебя лучше как спортсмен и человек. '
                          'Монеты сюда превращаются в навык и результат на поле.',
                      value: _awesomeness,
                      color: const Color(0xFF16FF76),
                      canIncrement: _remaining > 0,
                      canDecrement: _awesomeness > 0,
                      onIncrement: () => setState(() => _awesomeness++),
                      onDecrement: () => setState(() => _awesomeness--),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Мечты
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _nonsense >= 5 ? 0.4 : 1.0,
                  child: _BucketDragTarget(
                    canAccept: _remaining > 0,
                    onCoinDropped: () => setState(() => _dreams++),
                    child: _BucketRow(
                      emoji: '🌟',
                      label: 'Магазин мечтаний',
                      subtitle: 'Учёба · Чтение · Что-то полезное',
                      infoText: 'Медленная инвестиция в себя: учёба, чтение, планирование. '
                          'Эффект приходит через месяцы — но именно она отделяет победителей.',
                      value: _dreams,
                      color: const Color(0xFF60A5FA),
                      canIncrement: _remaining > 0,
                      canDecrement: _dreams > 0,
                      onIncrement: () => setState(() => _dreams++),
                      onDecrement: () => setState(() => _dreams--),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Фигня
                _BucketDragTarget(
                  canAccept: _remaining > 0,
                  onCoinDropped: () => setState(() => _nonsense++),
                  child: _BucketRow(
                    emoji: '🗑',
                    label: 'Магазин фигни',
                    subtitle: 'Соцсети · Стримы · Игры · Безделье',
                    infoText: 'Монеты Внимания, которые сгорают без следа. '
                        'Великие Чемпы заходят сюда редко. Докажи что ты в их числе.',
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
                  const SizedBox(height: 10),
                  _NonsenseWarning(
                    companionName: CompanionCopy.firstName(widget.companionId),
                    theme: theme,
                  ),
                ],

                const Spacer(),

                // Кнопка «Записать»
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _canSubmit
                          ? green
                          : Colors.white.withValues(alpha: 0.1),
                      foregroundColor: const Color(0xFF080D2A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _canSubmit ? _submit : null,
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF080D2A),
                            ),
                          )
                        : Text(
                            _remaining > 0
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
          ),
        ],
      ),
    );
  }

  // ─── Экран результата ─────────────────────────────────────────────────────

  Widget _buildResult(BuildContext context, ThemeData theme, Color green) {
    final earned = _earnedNc!;
    final streak = widget.safe.currentAttentionStreak();
    final config = widget.config;
    final isStreakComplete = streak > 0 && streak % config.streakLength == 0;
    final companionName = CompanionCopy.firstName(widget.companionId);
    final isNilli = widget.companionId == 'nilli';

    final neilMsg = isNilli
        ? 'Честно посмотрела на себя — это уже сила. +$earned NC. 🔥 День $streak из ${config.streakLength}'
        : 'Честно посмотрел на себя — это уже сила. +$earned NC. 🔥 День $streak из ${config.streakLength}';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Icon(
            isStreakComplete
                ? Icons.emoji_events_rounded
                : Icons.check_circle_outline_rounded,
            size: 56,
            color: green,
          ),
          const SizedBox(height: 12),
          Text(
            isStreakComplete
                ? 'Стрик ${config.streakLength} дней!'
                : 'Чекин записан',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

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
          const SizedBox(height: 14),

          // Легенда
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PieLegendItem(
                color: const Color(0xFF16FF76),
                label: 'Крутость',
                value: _awesomeness,
              ),
              const SizedBox(width: 20),
              _PieLegendItem(
                color: const Color(0xFF60A5FA),
                label: 'Мечты',
                value: _dreams,
              ),
              const SizedBox(width: 20),
              _PieLegendItem(
                color: const Color(0xFFFC4848),
                label: 'Фигня',
                value: _nonsense,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Лис Нил — сообщение
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🦊', style: TextStyle(fontSize: 24)),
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
                            : neilMsg,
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

  // ─── Сабмит ───────────────────────────────────────────────────────────────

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
      setState(() => _earnedNc = earned ?? widget.config.dailyNc);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

// ─── Пул монет ────────────────────────────────────────────────────────────────

class _CoinPool extends StatelessWidget {
  const _CoinPool({required this.remaining, required this.theme});

  final int remaining;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              remaining == 0
                  ? Icons.check_circle_rounded
                  : Icons.generating_tokens_rounded,
              size: 16,
              color: remaining == 0
                  ? theme.colorScheme.primary
                  : Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(width: 6),
            Text(
              remaining == 0
                  ? 'Все 10 монет распределены'
                  : 'Перетащи $remaining монет${_coinsLabel(remaining)} в ведра',
              style: theme.textTheme.bodySmall?.copyWith(
                color: remaining == 0
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.6),
                fontWeight:
                    remaining == 0 ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
        if (remaining > 0) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(remaining, (i) => const _DraggableCoin()),
          ),
        ],
      ],
    );
  }

  static String _coinsLabel(int n) {
    if (n == 1) return 'у';
    if (n >= 2 && n <= 4) return 'ы';
    return '';
  }
}

// ─── Одна перетаскиваемая монета ─────────────────────────────────────────────

class _DraggableCoin extends StatelessWidget {
  const _DraggableCoin();

  @override
  Widget build(BuildContext context) {
    return Draggable<_CoinData>(
      data: const _CoinData(),
      feedback: Material(
        color: Colors.transparent,
        child: _CoinFace(size: 44, dragging: true),
      ),
      childWhenDragging: _CoinFace(
        size: 38,
        dragging: false,
        opacity: 0.25,
      ),
      child: _CoinFace(size: 38, dragging: false),
    );
  }
}

class _CoinData {
  const _CoinData();
}

class _CoinFace extends StatelessWidget {
  const _CoinFace({
    required this.size,
    required this.dragging,
    this.opacity = 1.0,
  });

  final double size;
  final bool dragging;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const RadialGradient(
            colors: [Color(0xFFFFE066), Color(0xFFF59E0B)],
            center: Alignment(-0.3, -0.3),
          ),
          shape: BoxShape.circle,
          boxShadow: dragging
              ? [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                    blurRadius: 4,
                  ),
                ],
        ),
        child: Center(
          child: Text(
            '🪙',
            style: TextStyle(fontSize: size * 0.48),
          ),
        ),
      ),
    );
  }
}

// ─── DragTarget-обёртка для ведра ─────────────────────────────────────────────

class _BucketDragTarget extends StatelessWidget {
  const _BucketDragTarget({
    required this.canAccept,
    required this.onCoinDropped,
    required this.child,
  });

  final bool canAccept;
  final VoidCallback onCoinDropped;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_CoinData>(
      onWillAcceptWithDetails: (_) => canAccept,
      onAcceptWithDetails: (_) => onCoinDropped(),
      builder: (ctx, candidates, rejected) {
        final isHovered = candidates.isNotEmpty && canAccept;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isHovered
                ? Border.all(
                    color: Theme.of(ctx)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.7),
                    width: 2,
                  )
                : null,
            boxShadow: isHovered
                ? [
                    BoxShadow(
                      color: Theme.of(ctx)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.15),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
    );
  }
}

// ─── Строка ведра (+/− + счётчик) ─────────────────────────────────────────────

class _BucketRow extends StatelessWidget {
  const _BucketRow({
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.color,
    required this.canIncrement,
    required this.canDecrement,
    required this.onIncrement,
    required this.onDecrement,
    this.infoText,
    this.warningActive = false,
  });

  final String emoji;
  final String label;
  final String subtitle;
  final String? infoText;
  final int value;
  final Color color;
  final bool canIncrement;
  final bool canDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool warningActive;

  void _showInfo(BuildContext context) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0D1016),
        title: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          infoText!,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.85),
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Понял', style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      border: warningActive
          ? Border.all(color: const Color(0xFFFC4848).withValues(alpha: 0.4))
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (infoText != null)
                      GestureDetector(
                        onTap: () => _showInfo(context),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                  ],
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              _SmallBtn(
                icon: Icons.remove_rounded,
                onTap: canDecrement ? onDecrement : null,
                color: color,
              ),
              SizedBox(
                width: 36,
                child: Center(
                  child: Text(
                    '$value',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              _SmallBtn(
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

class _SmallBtn extends StatelessWidget {
  const _SmallBtn({required this.icon, required this.onTap, required this.color});

  final IconData icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color:
              enabled ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          color:
              enabled ? color : Colors.white.withValues(alpha: 0.15),
          size: 16,
        ),
      ),
    );
  }
}

// ─── Предупреждение о фигне ────────────────────────────────────────────────────

class _NonsenseWarning extends StatelessWidget {
  const _NonsenseWarning({required this.companionName, required this.theme});

  final String companionName;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
          const Text('🦊', style: TextStyle(fontSize: 16)),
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

// ─── Шапка Лиса Нила ──────────────────────────────────────────────────────────

class _CompanionHeader extends StatelessWidget {
  const _CompanionHeader({
    required this.companionId,
    required this.companionName,
    required this.isNilli,
    required this.message,
    required this.green,
    required this.theme,
  });

  final String companionId;
  final String companionName;
  final bool isNilli;
  final String message;
  final Color green;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              isNilli
                  ? 'assets/img/companion_nilli.jpg'
                  : 'assets/img/companion_neil.jpg',
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 18)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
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
                const SizedBox(height: 2),
                Text(
                  message,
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
    );
  }
}

// ─── Легенда пирога ────────────────────────────────────────────────────────────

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
              width: 9,
              height: 9,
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

// ─── CustomPainter: donut pie ─────────────────────────────────────────────────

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
    final radius = math.min(size.width, size.height) / 2 - 6;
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
          ..strokeWidth = 2,
      );
      startAngle += sweep;
    }

    // Donut hole
    canvas.drawCircle(
      center,
      radius * 0.52,
      Paint()..color = const Color(0xFF0F1642),
    );
  }

  @override
  bool shouldRepaint(_AttentionPiePainter old) =>
      old.awesomeness != awesomeness ||
      old.dreams != dreams ||
      old.nonsense != nonsense;
}
