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
    this.photoUploadedSlotKeys = const {},
    this.showParentDelete = false,
    this.onDeleteSlot,
    this.initialDayIndex,
    this.highlightSlotKey,
  });

  final Color green;
  final List<SafeScheduleEvent> events;
  final List<DepositCategory> categories;

  /// Слоты, по которым атлет уже приложил фото ([SafeScheduleEvent.scheduleSlotKey]).
  final Set<String> photoUploadedSlotKeys;

  /// Родитель (регулятор): показать крестик удаления у каждой строки.
  final bool showParentDelete;

  /// Удалить слот: [dayIndex] — день строки (0=Пн … 6=Вс).
  final Future<void> Function(SafeScheduleEvent event, int dayIndex)?
      onDeleteSlot;

  /// Начальный день вкладки (0=Пн … 6=Вс, 7=Все).
  final int? initialDayIndex;

  /// Подсветить строку слота после deep link из push.
  final String? highlightSlotKey;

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
    _selectedDayIndex = widget.initialDayIndex ??
        (DateTime.now().weekday - 1).clamp(0, 6);
  }

  @override
  void didUpdateWidget(covariant ChartScheduleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDayIndex != null &&
        widget.initialDayIndex != oldWidget.initialDayIndex) {
      _selectedDayIndex = widget.initialDayIndex!;
    }
  }

  bool _isHighlightedSlot(SafeScheduleEvent event, int dayIndex) {
    final key = widget.highlightSlotKey;
    if (key == null || key.isEmpty) return false;
    final slotKey = event.scheduleSlotKey(dayIndex);
    return key == slotKey || key.startsWith('$slotKey\x1f');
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

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  ({String label, Color color}) _slotStatusStyle(
    Color green,
    SafeScheduleEvent event,
    int dayIndex,
  ) {
    final slotKey = event.scheduleSlotKey(dayIndex);
    final uploaded = widget.photoUploadedSlotKeys.any(
      (key) => key == slotKey || key.startsWith('$slotKey\x1f'),
    );
    if (uploaded) {
      return (
        label: 'Фото загружено',
        color: green.withOpacity(0.88),
      );
    }
    return (
      label: 'Ожидание',
      color: Colors.white.withOpacity(0.5),
    );
  }

  Widget _parentDeleteTrailing(SafeScheduleEvent event, int dayIndex) {
    if (!widget.showParentDelete || widget.onDeleteSlot == null) {
      return const SizedBox.shrink();
    }
    return IconButton(
      icon: Icon(
        Icons.close_rounded,
        size: 18,
        color: Colors.white.withOpacity(0.5),
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      visualDensity: VisualDensity.compact,
      tooltip: 'Удалить',
      onPressed: () => widget.onDeleteSlot!(event, dayIndex),
    );
  }

  Widget _daySectionHeader(ThemeData theme, Color green, int dayIndex) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            _tabLabels[dayIndex],
            style: theme.textTheme.labelLarge?.copyWith(
              color: green.withOpacity(0.88),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(
              color: Colors.white.withOpacity(0.14),
              height: 1,
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _eventRow(
    ThemeData theme,
    Color green,
    SafeScheduleEvent event,
    int dayIndex,
  ) {
    final st = _slotStatusStyle(green, event, dayIndex);
    final icon = _iconsByCategoryId[event.categoryId] ?? Icons.category_rounded;
    final highlighted = _isHighlightedSlot(event, dayIndex);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DecoratedBox(
        decoration: highlighted
            ? BoxDecoration(
                color: green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: green.withOpacity(0.55)),
              )
            : const BoxDecoration(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: highlighted ? 8 : 0,
            vertical: highlighted ? 6 : 0,
          ),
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
                  event.subcategoryTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.95),
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  _formatTime(event.hour, event.minute),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withOpacity(0.55),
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
                '${event.rewardMH} МН',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: green.withOpacity(0.9),
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                st.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: st.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          _parentDeleteTrailing(event, dayIndex),
        ],
          ),
        ),
      ),
    );
  }

  List<Widget> _allTabChildren(ThemeData theme, Color green) {
    final widgets = <Widget>[];
    for (var d = 0; d < 7; d++) {
      final dayEvents = _eventsForDay(d);
      if (dayEvents.isEmpty) continue;
      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: 4));
      }
      widgets.add(_daySectionHeader(theme, green, d));
      for (final e in dayEvents) {
        widgets.add(_eventRow(theme, green, e, d));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = widget.green;
    final todayIdx = DateTime.now().weekday - 1;
    final dayIndex = _selectedDayIndex;
    final isAllTab = dayIndex == _allTabIndex;
    final events = isAllTab ? null : _eventsForDay(dayIndex);
    final allTabChildren = isAllTab ? _allTabChildren(theme, green) : null;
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
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: selected ? green : Colors.white.withOpacity(0.55),
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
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
                ),
              ),
              const SizedBox(height: 8),
              if (isAllTab)
                ...(allTabChildren!.isEmpty
                    ? [
                        Text(
                          'На неделю заявок нет',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.45),
                          ),
                        ),
                      ]
                    : allTabChildren)
              else if (events!.isEmpty)
                Text(
                  'На этот день заявок нет',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.45),
                  ),
                )
              else
                ...events.map((e) => _eventRow(theme, green, e, dayIndex)),
            ],
          ),
        ),
      ],
    );
  }
}
