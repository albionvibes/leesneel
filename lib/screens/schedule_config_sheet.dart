import 'package:flutter/material.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';

/// Модальное окно «Настроить график»: выбор дней недели (один или несколько),
/// настройка (категория, подкатегория, время, награда), сохранение.
void showScheduleConfigSheet(
  BuildContext context, {
  required SafeProvider safeProvider,
  VoidCallback? onSaved,
  /// Если задан — форма заполняется из этой записи и при сохранении она заменяется.
  /// Если `null` — добавляется новая запись, существующие не трогаются.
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
    'Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница', 'Суббота', 'Воскресенье',
  ];

  /// Выбранные дни (индекс 0 = Пн, 6 = Вс). Можно один или несколько.
  late List<bool> _selectedDays;
  int _selectedCategoryIndex = 0;
  int _selectedSubcategoryIndex = 0;
  TimeOfDay _eventTime = const TimeOfDay(hour: 16, minute: 0);
  final _rewardController = TextEditingController(text: '50');

  /// Индекс редактируемого события в [SafeProvider.data.scheduleEvents] (0 — первое).
  int? _editingEventIndex;

  @override
  void initState() {
    super.initState();
    _selectedDays = List.filled(7, false)..[0] = true;

    final saved = widget.safeProvider.data.scheduleEvents;
    final editIdx = widget.editingEventIndex;
    if (editIdx != null && editIdx >= 0 && editIdx < saved.length) {
      _editingEventIndex = editIdx;
      final ev = saved[editIdx];

      final selected = List.filled(7, false);
      for (final d in ev.dayIndices) {
        if (d >= 0 && d <= 6) selected[d] = true;
      }
      if (selected.every((e) => !e)) {
        selected[0] = true;
      }
      _selectedDays = selected;

      _eventTime = TimeOfDay(hour: ev.hour, minute: ev.minute);
      _rewardController.text = ev.rewardMH.toString();

      final categories = _categories;
      if (categories.isNotEmpty) {
        final catIndex =
            categories.indexWhere((c) => c.id == ev.categoryId);
        if (catIndex != -1) _selectedCategoryIndex = catIndex;

        final cat = categories[_selectedCategoryIndex.clamp(
          0,
          categories.length - 1,
        )];
        final subIndex = cat.subcategories
            .indexWhere((s) => s.title == ev.subcategoryTitle);
        if (subIndex != -1) _selectedSubcategoryIndex = subIndex;
      }
    } else {
      _editingEventIndex = null;
    }
  }

  @override
  void dispose() {
    _rewardController.dispose();
    super.dispose();
  }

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

  void _toggleDay(int index) {
    setState(() => _selectedDays[index] = !_selectedDays[index]);
  }

  List<int> get _selectedDayIndices {
    return List.generate(7, (i) => i).where((i) => _selectedDays[i]).toList();
  }

  String get _tasksTitle {
    final indices = _selectedDayIndices;
    if (indices.isEmpty) return 'Задачи';
    if (indices.length == 1) return 'Задачи на ${_dayFullNames[indices.first]}';
    final names = indices.map((i) => _dayLabels[i]).join(', ');
    return 'Задачи на $names';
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

  void _showFeedback({
    required String message,
    required bool success,
  }) {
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
          backgroundColor: success ? const Color(0xFF139C57) : const Color(0xFFB3261E),
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  Future<void> _cancelChanges() async {
    if (mounted) Navigator.of(context).pop();
  }

  void _saveEvent() {
    final days = _selectedDayIndices;
    if (days.isEmpty) {
      _showFeedback(
        message: 'Выберите хотя бы один день недели.',
        success: false,
      );
      return;
    }

    final categories = _categories;
    if (categories.isEmpty) {
      _showFeedback(
        message: 'Нет доступных категорий для добавления.',
        success: false,
      );
      return;
    }

    final catIndex =
        _selectedCategoryIndex.clamp(0, categories.length - 1);
    final cat = categories[catIndex];

    final subIndex = _selectedSubcategoryIndex.clamp(
      0,
      cat.subcategories.length - 1,
    );
    final sub = cat.subcategories[subIndex];

    final r = int.tryParse(_rewardController.text.trim());
    final reward = (r != null && r > 0) ? r : 50;

    final newEvent = SafeScheduleEvent(
      dayIndices: days,
      categoryId: cat.id,
      subcategoryTitle: sub.title,
      hour: _eventTime.hour,
      minute: _eventTime.minute,
      rewardMH: reward,
    );

    final list =
        List<SafeScheduleEvent>.from(widget.safeProvider.data.scheduleEvents);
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
        return;
      }
    }
    list.add(newEvent);
    _editingEventIndex = null;
    widget.safeProvider.setScheduleEvents(list);
    widget.onSaved?.call();

    _showFeedback(
      message: 'Событие успешно сохранено.',
      success: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = _categories[_selectedCategoryIndex];

    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHandle(),
              Padding(
            padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              8,
              LeesneelLayout.gutter,
              16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Настроить график',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  color: Colors.white.withOpacity(0.8),
                  onPressed: _cancelChanges,
                ),
              ],
            ),
          ),
              Expanded(
                child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(
                LeesneelLayout.gutter,
                0,
                LeesneelLayout.gutter,
                16,
              ),
              children: [
                // ДНИ НЕДЕЛИ
                Text(
                  'ДНИ НЕДЕЛИ',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white.withOpacity(0.6),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(7, (i) {
                    final selected = _selectedDays[i];
                    return Padding(
                      padding: EdgeInsets.only(right: i < 6 ? 8 : 0),
                      child: Material(
                        color: selected ? _green : Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: () => _toggleDay(i),
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: LeesneelLayout.gutter,
                              vertical: 10,
                            ),
                            child: Text(
                              _dayLabels[i],
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: selected
                                    ? Colors.black
                                    : Colors.white.withOpacity(0.8),
                                fontWeight:
                                    selected ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),
                // Задачи на [день/дни]
                Text(
                  _tasksTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                _buildChipSection(
                  theme,
                  'КАТЕГОРИЯ',
                  _categories.map((c) => c.title).toList(),
                  _selectedCategoryIndex,
                  (i) => setState(() {
                    _selectedCategoryIndex = i;
                    _selectedSubcategoryIndex = 0;
                  }),
                ),
                const SizedBox(height: 12),
                _buildChipSection(
                  theme,
                  'ПОДКАТЕГОРИЯ',
                  cat.subcategories.map((s) => s.title).toList(),
                  _selectedSubcategoryIndex,
                  (i) => setState(() => _selectedSubcategoryIndex = i),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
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
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        color: Colors.white,
                                      ),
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
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'НАГРАДА (МОНЕТЫ НИЛА)',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: Colors.white.withOpacity(0.6),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _rewardController,
                            keyboardType: TextInputType.number,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: Colors.white,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.08),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.15),
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: LeesneelLayout.gutter,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 24),
              ],
            ),
          ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              8,
              LeesneelLayout.gutter,
              24,
            ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveEvent,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Сохранить событие'),
                  ),
                ),
              ),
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

  Widget _buildChipSection(
    ThemeData theme,
    String label,
    List<String> options,
    int selectedIndex,
    ValueChanged<int> onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(options.length, (i) {
            final selected = i == selectedIndex;
            return Material(
              color: selected ? _green : Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeesneelLayout.gutter,
                    vertical: 10,
                  ),
                  child: Text(
                    options[i],
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected
                          ? Colors.black
                          : Colors.white.withOpacity(0.8),
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
