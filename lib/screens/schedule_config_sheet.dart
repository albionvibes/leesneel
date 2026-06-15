import 'package:flutter/material.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';

/// Модальное окно «Настроить график».
/// Публичный API не изменился: те же параметры, тот же вызов.
void showScheduleConfigSheet(
  BuildContext context, {
  required SafeProvider safeProvider,
  VoidCallback? onSaved,
  int? editingEventIndex,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => _ScheduleConfigSheet(
        scrollController: scrollController,
        safeProvider: safeProvider,
        onSaved: onSaved,
        editingEventIndex: editingEventIndex,
      ),
    ),
  );
}

enum _SheetView { list, form }

class _ScheduleConfigSheet extends StatefulWidget {
  const _ScheduleConfigSheet({
    required this.scrollController,
    required this.safeProvider,
    this.onSaved,
    this.editingEventIndex,
  });

  final ScrollController scrollController;
  final SafeProvider safeProvider;
  final VoidCallback? onSaved;
  final int? editingEventIndex;

  @override
  State<_ScheduleConfigSheet> createState() => _ScheduleConfigSheetState();
}

class _ScheduleConfigSheetState extends State<_ScheduleConfigSheet> {
  static const _surfaceColor = Color(0xFF0D1016);
  static const _green = Color(0xFF16FF76);
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  static const _dayLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const _dayFullNames = [
    'понедельник',
    'вторник',
    'среду',
    'четверг',
    'пятницу',
    'субботу',
    'воскресенье',
  ];

  late _SheetView _view;

  // Поля формы (используются только в _SheetView.form)
  late List<bool> _selectedDays;
  int _selectedCategoryIndex = 0;
  int _selectedSubcategoryIndex = 0;
  TimeOfDay _eventTime = const TimeOfDay(hour: 16, minute: 0);
  int? _editingEventIndex;

  /// Inline-редактирование времени существующего события (индекс в [_events]).
  int? _editingTimeEventIndex;
  TimeOfDay? _editingTimeDraft;

  @override
  void initState() {
    super.initState();
    widget.safeProvider.addListener(_onSafeProviderChanged);
    _selectedDays = List.filled(7, false)..[0] = true;

    final editIdx = widget.editingEventIndex;
    if (editIdx != null) {
      _view = _SheetView.form;
      _loadEventIntoForm(editIdx);
    } else {
      _view = _SheetView.list;
      _editingEventIndex = null;
    }
  }

  void _onSafeProviderChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.safeProvider.removeListener(_onSafeProviderChanged);
    super.dispose();
  }

  // ── Данные ────────────────────────────────────────────────────

  List<DepositCategory> get _categories {
    final raw = widget.safeProvider.data.depositCategories.isNotEmpty
        ? widget.safeProvider.data.depositCategories
        : defaultDepositCategories;
    return raw
        .map((cat) {
          final activeSubs = cat.subcategories.where((s) => s.active).toList();
          return cat.copyWith(subcategories: activeSubs);
        })
        .where((cat) => cat.subcategories.isNotEmpty)
        .toList();
  }

  List<SafeScheduleEvent> get _events =>
      widget.safeProvider.data.scheduleEvents;

  Map<String, IconData> get _iconsByCategoryId => {
        for (final c in _categories) c.id: c.icon,
      };

  // ── Навигация между видами ────────────────────────────────────

  void _openFormForNew() {
    _cancelEditingEventTime();
    setState(() {
      _view = _SheetView.form;
      _editingEventIndex = null;
      _selectedDays = List.filled(7, false)..[0] = true;
      _selectedCategoryIndex = 0;
      _selectedSubcategoryIndex = 0;
      _eventTime = const TimeOfDay(hour: 16, minute: 0);
    });
  }

  void _backToList() {
    _cancelEditingEventTime();
    setState(() => _view = _SheetView.list);
  }

  void _loadEventIntoForm(int idx) {
    final saved = widget.safeProvider.data.scheduleEvents;
    if (idx < 0 || idx >= saved.length) return;
    final ev = saved[idx];
    _editingEventIndex = idx;

    final selected = List.filled(7, false);
    for (final d in ev.dayIndices) {
      if (d >= 0 && d <= 6) selected[d] = true;
    }
    if (selected.every((e) => !e)) selected[0] = true;
    _selectedDays = selected;

    _eventTime = TimeOfDay(hour: ev.hour, minute: ev.minute);

    final categories = _categories;
    if (categories.isNotEmpty) {
      final catIndex = categories.indexWhere((c) => c.id == ev.categoryId);
      if (catIndex != -1) _selectedCategoryIndex = catIndex;
      final cat = categories[_selectedCategoryIndex.clamp(0, categories.length - 1)];
      final subIndex = cat.subcategories.indexWhere((s) => s.title == ev.subcategoryTitle);
      if (subIndex != -1) _selectedSubcategoryIndex = subIndex;
    }
  }

  // ── Логика формы ─────────────────────────────────────────────

  void _toggleDay(int index) {
    setState(() => _selectedDays[index] = !_selectedDays[index]);
  }

  void _selectAllDays() {
    setState(() => _selectedDays = List.filled(7, true));
  }

  List<int> get _selectedDayIndices =>
      List.generate(7, (i) => i).where((i) => _selectedDays[i]).toList();

  int get _selectedSubcategoryRewardMH {
    final categories = _categories;
    if (categories.isEmpty) return 0;
    final cat =
        categories[_selectedCategoryIndex.clamp(0, categories.length - 1)];
    final sub = cat.subcategories[
        _selectedSubcategoryIndex.clamp(0, cat.subcategories.length - 1)];
    return sub.costMH;
  }

  Future<void> _deleteEvent(int index) async {
    if (_editingTimeEventIndex == index) _cancelEditingEventTime();
    final list = List<SafeScheduleEvent>.from(_events);
    if (index >= 0 && index < list.length) list.removeAt(index);
    await widget.safeProvider.setScheduleEvents(list);
  }

  Future<void> _deleteTaskRow(SafeScheduleEvent event, int dayIndex) async {
    final idx = _events.indexOf(event);
    if (_editingTimeEventIndex == idx) _cancelEditingEventTime();
    await widget.safeProvider.removeScheduleDayFromEvent(event, dayIndex);
    if (!mounted) return;
    final editIdx = _editingEventIndex;
    if (editIdx != null && editIdx >= _events.length) {
      setState(() => _editingEventIndex = null);
    }
  }

  String get _tasksTitle {
    final indices = _selectedDayIndices;
    if (indices.isEmpty) return 'Задачи';
    if (indices.length == 1) {
      return 'Задачи на ${_dayFullNames[indices.first]}';
    }
    final names = indices.map((i) => _dayLabels[i]).join(', ');
    return 'Задачи на $names';
  }

  List<({SafeScheduleEvent event, int dayIndex, int eventIndex})>
      _taskRowsForSelectedDays() {
    final selected = _selectedDayIndices.toSet();
    if (selected.isEmpty) return [];
    final events = _events;
    final out = <({SafeScheduleEvent event, int dayIndex, int eventIndex})>[];
    for (var i = 0; i < events.length; i++) {
      final e = events[i];
      for (final d in e.dayIndices) {
        if (selected.contains(d)) {
          out.add((event: e, dayIndex: d, eventIndex: i));
        }
      }
    }
    out.sort((a, b) {
      final aM = a.event.hour * 60 + a.event.minute;
      final bM = b.event.hour * 60 + b.event.minute;
      return aM.compareTo(bM);
    });
    return out;
  }

  void _startEditingEventTime(int index) {
    final events = _events;
    if (index < 0 || index >= events.length) return;
    final ev = events[index];
    setState(() {
      _editingTimeEventIndex = index;
      _editingTimeDraft = TimeOfDay(hour: ev.hour, minute: ev.minute);
    });
  }

  void _cancelEditingEventTime() {
    setState(() {
      _editingTimeEventIndex = null;
      _editingTimeDraft = null;
    });
  }

  Future<void> _pickInlineEditTime() async {
    final draft = _editingTimeDraft;
    if (draft == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: draft,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: _green,
            surface: _surfaceColor,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _editingTimeDraft = picked);
  }

  bool _saveEditingEventTime(int index) {
    final draft = _editingTimeDraft;
    if (draft == null) return false;
    final list = List<SafeScheduleEvent>.from(_events);
    if (index < 0 || index >= list.length) return false;
    final old = list[index];
    if (old.hour == draft.hour && old.minute == draft.minute) {
      _cancelEditingEventTime();
      return true;
    }
    final updated = SafeScheduleEvent(
      dayIndices: old.dayIndices,
      categoryId: old.categoryId,
      subcategoryTitle: old.subcategoryTitle,
      hour: draft.hour,
      minute: draft.minute,
      rewardMH: old.rewardMH,
    );
    for (var i = 0; i < list.length; i++) {
      if (i == index) continue;
      if (updated.sharesTimeSlotWith(list[i])) {
        _showFeedback(
          message:
              'На это время уже запланировано другое событие. Укажите другое время.',
          success: false,
        );
        return false;
      }
    }
    list[index] = updated;
    widget.safeProvider.setScheduleEvents(list);
    widget.onSaved?.call();
    _cancelEditingEventTime();
    _showFeedback(message: 'Время обновлено.', success: true);
    return true;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _eventTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: _green,
            surface: _surfaceColor,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _eventTime = picked);
  }

  void _showFeedback({required String message, required bool success}) {
    if (!mounted) return;
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? Icons.check_circle_rounded : Icons.error_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor:
              success ? const Color(0xFF139C57) : const Color(0xFFB3261E),
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: EdgeInsets.fromLTRB(
            14,
            MediaQuery.of(context).padding.top + 8,
            14,
            0,
          ),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  SafeScheduleEvent? _eventFromForm(List<int> days) {
    if (days.isEmpty) {
      _showFeedback(
        message: 'Выберите хотя бы один день недели.',
        success: false,
      );
      return null;
    }
    final categories = _categories;
    if (categories.isEmpty) {
      _showFeedback(
        message: 'Нет доступных категорий для добавления.',
        success: false,
      );
      return null;
    }
    final cat =
        categories[_selectedCategoryIndex.clamp(0, categories.length - 1)];
    final sub = cat.subcategories[
        _selectedSubcategoryIndex.clamp(0, cat.subcategories.length - 1)];
    final reward = sub.costMH;
    if (reward <= 0) {
      _showFeedback(
        message:
            'Укажите стоимость вклада в настройках стоимости вкладов.',
        success: false,
      );
      return null;
    }
    return SafeScheduleEvent(
      dayIndices: days,
      categoryId: cat.id,
      subcategoryTitle: sub.title,
      hour: _eventTime.hour,
      minute: _eventTime.minute,
      rewardMH: reward,
    );
  }

  bool _persistEvent(SafeScheduleEvent newEvent,
      {required String successMessage}) {
    final list = List<SafeScheduleEvent>.from(_events);
    final idx = _editingEventIndex;
    if (idx != null && idx >= 0 && idx < list.length) {
      list.removeAt(idx);
    }
    for (final e in list) {
      if (newEvent.sharesTimeSlotWith(e)) {
        _showFeedback(
          message:
              'На это время уже запланировано другое событие. Укажите другое время.',
          success: false,
        );
        return false;
      }
    }
    list.add(newEvent);
    _editingEventIndex = null;
    widget.safeProvider.setScheduleEvents(list);
    widget.onSaved?.call();
    _showFeedback(message: successMessage, success: true);
    return true;
  }

  void _saveFormEvent() {
    final newEvent = _eventFromForm(_selectedDayIndices);
    if (newEvent == null) return;
    final saved = _persistEvent(
      newEvent,
      successMessage: _editingEventIndex != null
          ? 'Событие обновлено.'
          : 'Событие добавлено.',
    );
    if (saved) setState(() => _view = _SheetView.list);
  }

  // ── Утилиты ───────────────────────────────────────────────────

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatDays(List<int> indices) {
    if (indices.length == 7) return 'Каждый день';
    final sorted = List<int>.from(indices)..sort();
    return sorted.map((i) => _dayLabels[i]).join(' · ');
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            children: [
              _buildHandle(),
              _buildHeader(),
              Expanded(
                child: _view == _SheetView.list
                    ? _buildListView()
                    : _buildFormView(),
              ),
              _buildBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.3),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final isForm = _view == _SheetView.form;
    final title = isForm
        ? (_editingEventIndex != null
            ? 'Редактировать событие'
            : 'Новое событие')
        : 'Настроить график';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isForm ? 4 : LeesneelLayout.gutter,
        8,
        4,
        16,
      ),
      child: Row(
        children: [
          if (isForm)
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              color: Colors.white.withOpacity(0.8),
              onPressed: _backToList,
            ),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!isForm)
            IconButton(
              icon: const Icon(Icons.close),
              color: Colors.white.withOpacity(0.8),
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }

  // ── LIST VIEW ─────────────────────────────────────────────────

  Widget _buildListView() {
    final events = _events;
    if (events.isEmpty) return _buildEmptyState();
    return _buildEventCards(events);
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _green.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                size: 36,
                color: _green.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Расписание пока пустое',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Добавьте первое событие — ребёнок увидит его в Календаре и не пропустит',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.5),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventCards(List<SafeScheduleEvent> events) {
    return ListView.separated(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(
        LeesneelLayout.gutter,
        0,
        LeesneelLayout.gutter,
        16,
      ),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) =>
          _buildEventCard(events[index], index),
    );
  }

  Widget _buildEventCard(SafeScheduleEvent event, int index) {
    final theme = Theme.of(context);
    final icon =
        _iconsByCategoryId[event.categoryId] ?? Icons.event_rounded;
    final daysLabel = _formatDays(event.dayIndices);
    final isEditingTime = _editingTimeEventIndex == index;

    return Material(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _green.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: _green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.subcategoryTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        daysLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Flexible(
                        child: _buildEventTimeDisplay(theme, event, index),
                      ),
                    ],
                  ),
                  if (isEditingTime) ...[
                    const SizedBox(height: 8),
                    _buildInlineTimeEditActions(theme, index),
                  ],
                ],
              ),
            ),
            Text(
              '${event.rewardMH} МН',
              style: theme.textTheme.labelLarge?.copyWith(
                color: _green,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!isEditingTime) _buildEventRowActions(index, onDelete: () => _deleteEvent(index)),
          ],
        ),
      ),
    );
  }

  Widget _buildEventTimeDisplay(
    ThemeData theme,
    SafeScheduleEvent event,
    int eventIndex,
  ) {
    final isEditing = _editingTimeEventIndex == eventIndex;
    final time = isEditing
        ? _editingTimeDraft!
        : TimeOfDay(hour: event.hour, minute: event.minute);
    final label = _formatTime(time);

    if (!isEditing) {
      return Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: Colors.white.withOpacity(0.5),
        ),
      );
    }

    return Material(
      color: _green.withOpacity(0.12),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: _pickInlineEditTime,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _green,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.schedule_rounded,
                size: 14,
                color: _green.withOpacity(0.9),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInlineTimeEditActions(ThemeData theme, int eventIndex) {
    return Row(
      children: [
        TextButton(
          onPressed: () => _saveEditingEventTime(eventIndex),
          style: TextButton.styleFrom(
            foregroundColor: _green,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Сохранить'),
        ),
        TextButton(
          onPressed: _cancelEditingEventTime,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white.withOpacity(0.6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Отмена'),
        ),
      ],
    );
  }

  Widget _buildEventRowActions(
    int eventIndex, {
    required VoidCallback onDelete,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            Icons.edit_rounded,
            size: 18,
            color: Colors.white.withOpacity(0.35),
          ),
          onPressed: () => _startEditingEventTime(eventIndex),
          tooltip: 'Изменить время',
        ),
        IconButton(
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 18,
            color: Color(0xFFE85D5D),
          ),
          onPressed: onDelete,
          tooltip: 'Удалить',
        ),
      ],
    );
  }

  List<Widget> _buildExistingTasksSection(ThemeData theme) {
    final rows = _taskRowsForSelectedDays();
    if (rows.isEmpty) {
      return [
        Text(
          'Нет запланированных задач',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white.withOpacity(0.45),
          ),
        ),
      ];
    }
    return rows
        .map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildTaskTile(
              theme,
              row.event,
              row.eventIndex,
              onDelete: () => _deleteTaskRow(row.event, row.dayIndex),
            ),
          ),
        )
        .toList();
  }

  Widget _buildTaskTile(
    ThemeData theme,
    SafeScheduleEvent event,
    int eventIndex, {
    required VoidCallback onDelete,
  }) {
    final icon =
        _iconsByCategoryId[event.categoryId] ?? Icons.event_rounded;
    final isEditingTime = _editingTimeEventIndex == eventIndex;

    return Material(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Colors.white.withOpacity(0.75)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.subcategoryTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _buildEventTimeDisplay(theme, event, eventIndex),
                  if (isEditingTime) ...[
                    const SizedBox(height: 6),
                    _buildInlineTimeEditActions(theme, eventIndex),
                  ],
                ],
              ),
            ),
            Text(
              '${event.rewardMH} МН',
              style: theme.textTheme.labelLarge?.copyWith(
                color: _green,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!isEditingTime)
              _buildEventRowActions(eventIndex, onDelete: onDelete),
          ],
        ),
      ),
    );
  }

  // ── FORM VIEW ─────────────────────────────────────────────────

  Widget _buildFormView() {
    final theme = Theme.of(context);
    final categories = _categories;
    if (categories.isEmpty) {
      return Center(
        child: Text(
          'Нет доступных категорий',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: Colors.white.withOpacity(0.5)),
        ),
      );
    }
    final cat =
        categories[_selectedCategoryIndex.clamp(0, categories.length - 1)];

    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(
        LeesneelLayout.gutter,
        0,
        LeesneelLayout.gutter,
        16,
      ),
      children: [
        // Категория — горизонтальный скролл
        Text(
          'КАТЕГОРИЯ',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        _buildCategoryRow(theme, categories),
        const SizedBox(height: 16),

        // Подкатегория
        Text(
          'ПОДКАТЕГОРИЯ',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        _buildSubcategoryRow(theme, cat),
        const SizedBox(height: 16),

        // Время + Монеты
        Row(
          children: [
            Expanded(child: _buildTimeField(theme)),
            const SizedBox(width: 12),
            Expanded(child: _buildRewardField(theme)),
          ],
        ),
        const SizedBox(height: 24),

        // Дни — внутри формы
        Text(
          'НА КАКИЕ ДНИ?',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 10),
        _buildDaysSelector(theme),
        const SizedBox(height: 10),
        _buildAllDaysShortcut(theme),
        const SizedBox(height: 24),
        Text(
          _tasksTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ..._buildExistingTasksSection(theme),
      ],
    );
  }

  Widget _buildCategoryRow(
      ThemeData theme, List<DepositCategory> categories) {
    return Stack(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(categories.length, (i) {
              final selected = i == _selectedCategoryIndex;
              return Padding(
                padding:
                    EdgeInsets.only(right: i < categories.length - 1 ? 8 : 0),
                child: _buildChip(
                  theme,
                  label: categories[i].title,
                  icon: categories[i].icon,
                  selected: selected,
                  onTap: () => setState(() {
                    _selectedCategoryIndex = i;
                    _selectedSubcategoryIndex = 0;
                  }),
                ),
              );
            }),
          ),
        ),
        // Fade-gradient справа — сигнал что можно скроллить
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      _surfaceColor.withOpacity(0),
                      _surfaceColor,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubcategoryRow(ThemeData theme, DepositCategory cat) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(cat.subcategories.length, (i) {
        final selected = i == _selectedSubcategoryIndex;
        return _buildChip(
          theme,
          label: cat.subcategories[i].title,
          selected: selected,
          onTap: () => setState(() => _selectedSubcategoryIndex = i),
        );
      }),
    );
  }

  Widget _buildChip(
    ThemeData theme, {
    required String label,
    IconData? icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? _green : Colors.white.withOpacity(0.10),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? Colors.black
                      : Colors.white.withOpacity(0.8),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected
                      ? Colors.black
                      : Colors.white.withOpacity(0.8),
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeField(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ВРЕМЯ',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Material(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: _pickTime,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LeesneelLayout.gutter,
                vertical: 12,
              ),
              child: Row(
                children: [
                  Text(
                    _formatTime(_eventTime),
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.schedule_rounded,
                    size: 20,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRewardField(ThemeData theme) {
    final reward = _selectedSubcategoryRewardMH;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'МОНЕТЫ НИЛА',
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: LeesneelLayout.gutter,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Text(
            '$reward',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withOpacity(0.45),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDaysSelector(ThemeData theme) {
    return Row(
      children: List.generate(7, (i) {
        final selected = _selectedDays[i];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 6 ? 6 : 0),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _toggleDay(i),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? _green.withOpacity(0.12)
                        : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? _green
                          : Colors.white.withOpacity(0.15),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  child: Text(
                    _dayLabels[i],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: selected
                          ? _green
                          : Colors.white.withOpacity(0.8),
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAllDaysShortcut(ThemeData theme) {
    final allSelected = _selectedDays.every((d) => d);
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: allSelected ? null : _selectAllDays,
        icon: Icon(
          allSelected
              ? Icons.check_rounded
              : Icons.select_all_rounded,
          size: 16,
        ),
        label: Text(allSelected ? 'Все дни выбраны' : 'Каждый день'),
        style: OutlinedButton.styleFrom(
          foregroundColor: allSelected
              ? Colors.white.withOpacity(0.3)
              : _green,
          side: BorderSide(
            color: allSelected
                ? Colors.white.withOpacity(0.15)
                : _green.withOpacity(0.5),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // ── BOTTOM ACTIONS ────────────────────────────────────────────

  Widget _buildBottomActions() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        LeesneelLayout.gutter,
        8,
        LeesneelLayout.gutter,
        24,
      ),
      decoration: BoxDecoration(
        color: _surfaceColor,
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
      ),
      child: _view == _SheetView.list
          ? _buildListActions(theme)
          : _buildFormActions(theme),
    );
  }

  Widget _buildListActions(ThemeData theme) {
    final hasEvents = _events.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: hasEvents
              ? OutlinedButton.icon(
                  onPressed: _openFormForNew,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Добавить событие'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _green,
                    side: const BorderSide(color: _green),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                )
              : FilledButton.icon(
                  onPressed: _openFormForNew,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Добавить событие'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
        ),
        if (hasEvents) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Сохранить график'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormActions(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _saveFormEvent,
        style: FilledButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          _editingEventIndex != null ? 'Сохранить изменения' : 'Добавить',
        ),
      ),
    );
  }
}
