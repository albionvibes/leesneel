import 'package:flutter/material.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import 'glass_card.dart';

/// Табы по дням и список событий графика вкладов.
class ChartScheduleView extends StatefulWidget {
  const ChartScheduleView({
    super.key,
    required this.green,
    required this.events,
    required this.categories,
  });

  final Color green;
  final List<SafeScheduleEvent> events;
  final List<DepositCategory> categories;

  @override
  State<ChartScheduleView> createState() => _ChartScheduleViewState();
}

class _ChartScheduleViewState extends State<ChartScheduleView> {
  static const _tabLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс', 'Все'];
  static const _allTabIndex = 7;

  late int _selectedDayIndex;

  @override
  void initState() {
    super.initState();
    _selectedDayIndex = (DateTime.now().weekday - 1).clamp(0, 6);
  }

  Map<String, IconData> get _iconsByCategoryId => {
        for (final c in widget.categories) c.id: c.icon,
      };

  List<SafeScheduleEvent> _eventsForDay(int dayIndex) {
    final list =
        widget.events.where((e) => e.dayIndices.contains(dayIndex)).toList()
          ..sort((a, b) {
            final aM = a.hour * 60 + a.minute;
            final bM = b.hour * 60 + b.minute;
            return aM.compareTo(bM);
          });
    return list;
  }

  int _countForDay(int dayIndex) => _eventsForDay(dayIndex).length;

  int _countAllSlots() {
    var n = 0;
    for (var d = 0; d < 7; d++) {
      n += _countForDay(d);
    }
    return n;
  }

  List<({SafeScheduleEvent event, int dayIndex})> _eventsForAllTab() {
    final out = <({SafeScheduleEvent event, int dayIndex})>[];
    for (final e in widget.events) {
      final days = [...e.dayIndices]..sort();
      for (final d in days) {
        if (d >= 0 && d <= 6) {
          out.add((event: e, dayIndex: d));
        }
      }
    }
    out.sort((a, b) {
      final c = a.dayIndex.compareTo(b.dayIndex);
      if (c != 0) return c;
      final aM = a.event.hour * 60 + a.event.minute;
      final bM = b.event.hour * 60 + b.event.minute;
      return aM.compareTo(bM);
    });
    return out;
  }

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = widget.green;
    final todayIdx = DateTime.now().weekday - 1;
    final dayIndex = _selectedDayIndex;
    final isAllTab = dayIndex == _allTabIndex;
    final events = isAllTab ? null : _eventsForDay(dayIndex);
    final allRows = isAllTab ? _eventsForAllTab() : null;
    final isToday = !isAllTab && dayIndex == todayIdx;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: List.generate(_tabLabels.length, (i) {
            final selected = i == _selectedDayIndex;
            final count = i == _allTabIndex ? _countAllSlots() : _countForDay(i);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < _tabLabels.length - 1 ? 4 : 0),
                child: Material(
                  color: selected ? green.withOpacity(0.18) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedDayIndex = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 1),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _tabLabels[i],
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: selected ? green : Colors.white.withOpacity(0.55),
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              fontSize: i == _allTabIndex ? 10 : 11,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            constraints: const BoxConstraints(minWidth: 16),
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: count == 0
                                  ? Colors.white.withOpacity(0.04)
                                  : selected
                                      ? green.withOpacity(0.95)
                                      : Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: count == 0
                                    ? Colors.white.withOpacity(0.08)
                                    : selected
                                        ? green.withOpacity(0.35)
                                        : Colors.white.withOpacity(0.18),
                              ),
                            ),
                            child: Text(
                              count > 99 ? '99+' : '$count',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: count == 0
                                    ? Colors.white.withOpacity(0.35)
                                    : selected
                                        ? const Color(0xFF0D1016)
                                        : Colors.white.withOpacity(0.88),
                                fontWeight: FontWeight.w800,
                                fontSize: 8,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        GlassCard(
          borderRadius: BorderRadius.circular(14),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAllTab
                    ? 'Все · неделя'
                    : isToday
                        ? '${_tabLabels[dayIndex]} · Сегодня'
                        : _tabLabels[dayIndex],
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isToday || isAllTab ? green : Colors.white.withOpacity(0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              if (isAllTab)
                ...(allRows!.isEmpty
                    ? [
                        Text(
                          'На неделю заявок нет',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.45),
                          ),
                        ),
                      ]
                    : allRows.map((row) {
                        final e = row.event;
                        final icon = _iconsByCategoryId[e.categoryId] ?? Icons.category_rounded;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Icon(
                                  icon,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.subcategoryTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: Colors.white.withOpacity(0.95),
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '${_tabLabels[row.dayIndex]} · ${_formatTime(e.hour, e.minute)}',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${e.rewardMH} МН',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: green.withOpacity(0.9),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    'Ожидание',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }))
              else if (events!.isEmpty)
                Text(
                  'На этот день заявок нет',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.45),
                  ),
                )
              else
                ...events.map((e) {
                  final icon = _iconsByCategoryId[e.categoryId] ?? Icons.category_rounded;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            icon,
                            size: 16,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.subcategoryTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withOpacity(0.95),
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _formatTime(e.hour, e.minute),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${e.rewardMH} МН',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: green.withOpacity(0.9),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Ожидание',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}
