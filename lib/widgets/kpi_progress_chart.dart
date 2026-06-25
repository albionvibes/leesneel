import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/kpi_models.dart';

enum KpiChartPeriod { week7, month1, month3, month6, year1 }

extension KpiChartPeriodLabel on KpiChartPeriod {
  String get label {
    switch (this) {
      case KpiChartPeriod.week7:
        return '7д';
      case KpiChartPeriod.month1:
        return '1м';
      case KpiChartPeriod.month3:
        return '3м';
      case KpiChartPeriod.month6:
        return '6м';
      case KpiChartPeriod.year1:
        return '1г';
    }
  }

  Duration get duration {
    switch (this) {
      case KpiChartPeriod.week7:
        return const Duration(days: 7);
      case KpiChartPeriod.month1:
        return const Duration(days: 30);
      case KpiChartPeriod.month3:
        return const Duration(days: 90);
      case KpiChartPeriod.month6:
        return const Duration(days: 180);
      case KpiChartPeriod.year1:
        return const Duration(days: 365);
    }
  }
}

/// Линейный график прогресса KPI с пунктирной линией цели.
class KpiProgressChart extends StatefulWidget {
  const KpiProgressChart({
    super.key,
    required this.skill,
    required this.entries,
    required this.goals,
    this.initialPeriod = KpiChartPeriod.month1,
    this.height = 220,
  });

  final KpiSkill skill;
  final List<KpiEntry> entries;
  final List<KpiGoal> goals;
  final KpiChartPeriod initialPeriod;
  final double height;

  @override
  State<KpiProgressChart> createState() => _KpiProgressChartState();
}

class _KpiProgressChartState extends State<KpiProgressChart> {
  late KpiChartPeriod _period;

  static const _green = Color(0xFF16FF76);
  static const _grey = Color(0xFF4A5568);
  static const _targetColor = Color(0xFF4A90D9);

  @override
  void initState() {
    super.initState();
    _period = widget.initialPeriod;
  }

  List<KpiEntry> get _filteredEntries {
    final cutoff = DateTime.now().subtract(_period.duration);
    return widget.entries
        .where((e) => e.createdAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = _filteredEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPeriodToggle(theme),
        const SizedBox(height: 12),
        SizedBox(
          height: widget.height,
          child: entries.isEmpty ? _buildEmpty(theme) : _buildChart(entries),
        ),
      ],
    );
  }

  Widget _buildPeriodToggle(ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: KpiChartPeriod.values.map((p) {
          final active = p == _period;
          return GestureDetector(
            onTap: () => setState(() => _period = p),
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: active
                    ? _green.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: active
                      ? _green.withValues(alpha: 0.6)
                      : Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Text(
                p.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: active ? _green : Colors.white.withValues(alpha: 0.5),
                  fontWeight:
                      active ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme) {
    return Center(
      child: Text(
        'Нет данных за выбранный период',
        style: theme.textTheme.bodySmall
            ?.copyWith(color: Colors.white.withValues(alpha: 0.35)),
      ),
    );
  }

  Widget _buildChart(List<KpiEntry> entries) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final startMs = entries.first.createdAt.millisecondsSinceEpoch.toDouble();
    final endMs = entries.last.createdAt.millisecondsSinceEpoch.toDouble();

    final spots = entries
        .map((e) => FlSpot(
              e.createdAt.millisecondsSinceEpoch.toDouble(),
              e.value,
            ))
        .toList();

    final allValues = entries.map((e) => e.value).toList();
    final goalValues = widget.goals.map((g) => g.targetValue).toList();
    final allNums = [...allValues, ...goalValues];
    final minY = allNums.reduce((a, b) => a < b ? a : b);
    final maxY = allNums.reduce((a, b) => a > b ? a : b);
    final pad = (maxY - minY) == 0 ? 5.0 : (maxY - minY) * 0.15;

    // Строим горизонтальные линии целей
    final extraLines = <HorizontalLine>[];
    for (final goal in widget.goals) {
      extraLines.add(HorizontalLine(
        y: goal.targetValue,
        color: _targetColor.withValues(alpha: 0.7),
        strokeWidth: 1.5,
        dashArray: [6, 4],
        label: HorizontalLineLabel(
          show: true,
          alignment: Alignment.topRight,
          labelResolver: (line) =>
              _fmtVal(goal.targetValue, widget.skill.unit),
          style: const TextStyle(
            color: _targetColor,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ));
    }

    // Вертикальные маркеры смены цели
    final extraVertical = <VerticalLine>[];
    for (var i = 1; i < widget.goals.length; i++) {
      extraVertical.add(VerticalLine(
        x: widget.goals[i].createdAt.millisecondsSinceEpoch.toDouble(),
        color: _targetColor.withValues(alpha: 0.4),
        strokeWidth: 1,
        dashArray: [4, 4],
      ));
    }

    return LineChart(
      LineChartData(
        minX: startMs,
        maxX: endMs,
        minY: minY - pad,
        maxY: maxY + pad,
        clipData: const FlClipData.all(),
        extraLinesData: ExtraLinesData(
          horizontalLines: extraLines,
          verticalLines: extraVertical,
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY + 2 * pad) / 4,
          getDrawingHorizontalLine: (v) => FlLine(
            color: Colors.white.withValues(alpha: 0.06),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              getTitlesWidget: (v, meta) => Text(
                _fmtNum(v),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 10,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: (endMs - startMs) / 4,
              getTitlesWidget: (v, meta) {
                final dt =
                    DateTime.fromMillisecondsSinceEpoch(v.toInt());
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${dt.day}.${dt.month.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
          rightTitles:

              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: _green,
            barWidth: 2,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, p1, p2, index) {
                final entry = entries[index];
                final color =
                    entry.achievedGoal ? _green : _grey;
                return FlDotCirclePainter(
                  radius: 4,
                  color: color,
                  strokeWidth: 1.5,
                  strokeColor: Colors.black,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _green.withValues(alpha: 0.15),
                  _green.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF1A2040),
            getTooltipItems: (spots) => spots.map((s) {
              final entry = entries[s.spotIndex];
              return LineTooltipItem(
                '${_fmtVal(entry.value, widget.skill.unit)}\n',
                const TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(
                    text: _formatDate(entry.createdAt),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  static String _fmtVal(double v, String unit) {
    final num = v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
    return '$num $unit';
  }

  static String _fmtNum(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  static String _formatDate(DateTime dt) =>
      '${dt.day}.${dt.month.toString().padLeft(2, '0')}';
}
