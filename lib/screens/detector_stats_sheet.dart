import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/safe_dashboard_data.dart';
import '../widgets/glass_card.dart';

Future<void> showDetectorStatsSheet({
  required BuildContext context,
  required List<AttentionEntry> entries,
}) {
  // entries уже загружены — провайдеры не нужны, нет риска ProviderNotFoundException
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DetectorStatsSheet(entries: entries),
  );
}

class _DetectorStatsSheet extends StatefulWidget {
  const _DetectorStatsSheet({required this.entries});
  final List<AttentionEntry> entries;

  @override
  State<_DetectorStatsSheet> createState() => _DetectorStatsSheetState();
}

class _DetectorStatsSheetState extends State<_DetectorStatsSheet> {
  // null = всё время
  int? _days = 7;

  List<AttentionEntry> get _filtered {
    if (_days == null) return widget.entries;
    final cutoff = DateTime.now().subtract(Duration(days: _days!));
    return widget.entries.where((e) {
      final d = DateTime.tryParse(e.dateIso);
      return d != null && !d.isBefore(cutoff);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final filtered = _filtered;
    final count = filtered.length;

    int totalA = 0, totalD = 0, totalN = 0;
    for (final e in filtered) {
      totalA += e.awesomenessCoins;
      totalD += e.dreamsCoins;
      totalN += e.nonsenseCoins;
    }
    final total = totalA + totalD + totalN;

    String pct(int v) =>
        total == 0 ? '0%' : '${(v / total * 100).round()}%';

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F1642),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ручка
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Row(
                children: [
                  Text(
                    'Статистика',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    count == 0
                        ? 'нет данных'
                        : '$count ${_daysLabel(count)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Период
              Row(
                children: [
                  _PeriodChip(
                    label: '7 дней',
                    active: _days == 7,
                    green: green,
                    onTap: () => setState(() => _days = 7),
                  ),
                  const SizedBox(width: 8),
                  _PeriodChip(
                    label: '30 дней',
                    active: _days == 30,
                    green: green,
                    onTap: () => setState(() => _days = 30),
                  ),
                  const SizedBox(width: 8),
                  _PeriodChip(
                    label: 'Всё время',
                    active: _days == null,
                    green: green,
                    onTap: () => setState(() => _days = null),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              if (total == 0) ...[
                SizedBox(
                  height: 160,
                  child: Center(
                    child: Text(
                      'Нет чекинов за этот период',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                // Donut pie
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CustomPaint(
                    painter: _StatsPiePainter(
                      awesomeness: totalA,
                      dreams: totalD,
                      nonsense: totalN,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Сводка
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatCell(
                        label: 'Крутость',
                        value: pct(totalA),
                        color: const Color(0xFF16FF76),
                      ),
                      _Divider(),
                      _StatCell(
                        label: 'Мечты',
                        value: pct(totalD),
                        color: const Color(0xFF60A5FA),
                      ),
                      _Divider(),
                      _StatCell(
                        label: 'Фигня',
                        value: pct(totalN),
                        color: const Color(0xFFFC4848),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  static String _daysLabel(int n) {
    if (n == 1) return 'чекин';
    if (n >= 2 && n <= 4) return 'чекина';
    return 'чекинов';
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? green.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? green.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: active ? green : Colors.white.withValues(alpha: 0.5),
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

class _StatsPiePainter extends CustomPainter {
  const _StatsPiePainter({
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
    final radius = math.min(size.width, size.height) / 2 - 4;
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
  bool shouldRepaint(_StatsPiePainter old) =>
      old.awesomeness != awesomeness ||
      old.dreams != dreams ||
      old.nonsense != nonsense;
}
