import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';
import '../widgets/glass_card.dart';
import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';
import 'athlete_sport_contribution_sheet.dart';

/// События графика вкладов для одной категории (Спорт, Поведение, IQ, Спецпроект).
///
/// [embedded] + [onEmbeddedBack] — вложение во вкладку «Сейф»; иначе полноэкранный маршрут.
class AthleteSportEventsPage extends StatefulWidget {
  const AthleteSportEventsPage({
    super.key,
    required this.companionId,
    required this.categoryId,
    this.embedded = false,
    this.onEmbeddedBack,
  }) : assert(!embedded || onEmbeddedBack != null);

  final String companionId;

  /// Категория вклада ([DepositCategory.id]): только её события.
  final String categoryId;

  final bool embedded;
  final VoidCallback? onEmbeddedBack;

  static String companionAssetPath(String id) {
    switch (id) {
      case 'nilli':
        return 'assets/img/companion_nilli.jpg';
      case 'neil':
      default:
        return 'assets/img/companion_neil.jpg';
    }
  }

  @override
  State<AthleteSportEventsPage> createState() => _AthleteSportEventsPageState();
}

class _AthleteSportEventsPageState extends State<AthleteSportEventsPage> {
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = depositCategorySafeAccentColor(widget.categoryId);
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final categories = data.depositCategories.isNotEmpty
        ? data.depositCategories
        : defaultDepositCategories;
    final category = categories.cast<DepositCategory?>().firstWhere(
      (c) => c?.id == widget.categoryId,
      orElse: () => null,
    );
    final alwaysActiveSubs = category == null
        ? const <DepositSubcategory>[]
        : category.subcategories.where((s) => s.active).toList();
    final allRows = buildAthleteScheduleRows(data.scheduleEvents);
    final rows = allRows.where((r) {
      final resolvedCategoryId = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: r.event.categoryId,
        subcategoryTitle: r.event.subcategoryTitle,
      );
      return resolvedCategoryId == widget.categoryId;
    }).toList();
    final uploadedSlotKeys = data.scheduleSlotPhotoUploadedKeys.toSet();
    final rowsByCategory = _groupRowsByCategory(rows, categories);
    final selectedRowsByCategory = _selectedRowsByCategory(rowsByCategory);

    final screenTitle = championSafeDepositButtonLabelForId(
      categories,
      widget.categoryId,
    );
    final mascotHint = rows.isEmpty && alwaysActiveSubs.isEmpty
        ? 'В категории «$screenTitle» пока нет вкладов. Попроси регулятора настроить стоимость вкладов или добавить слоты в расписание.'
        : 'Базовые вклады доступны всегда, а слоты из календаря — только в выбранные дни. Выполни вклад и отправь фото на проверку.';

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF0D1016),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(8),
            ),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            onPressed: () {
              if (widget.embedded) {
                widget.onEmbeddedBack?.call();
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          screenTitle,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(36),
                child: Image.asset(
                  AthleteSportEventsPage.companionAssetPath(widget.companionId),
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => CircleAvatar(
                    radius: 36,
                    backgroundColor: accent.withOpacity(0.2),
                    child: Icon(Icons.person_rounded, color: accent, size: 36),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    mascotHint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (rowsByCategory.length > 1) ...[
          const SizedBox(height: 8),
          _buildCategoryFilterChips(
            context: context,
            categories: categories,
            rowsByCategory: rowsByCategory,
          ),
        ],
        const SizedBox(height: 10),
        Expanded(
          child: rows.isEmpty && alwaysActiveSubs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeesneelLayout.gutter,
                    ),
                    child: Text(
                      'В этой категории пока нет активных вкладов',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withOpacity(0.45),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (alwaysActiveSubs.isNotEmpty) ...[
                      _buildAlwaysActiveSection(
                        context: context,
                        categories: categories,
                        subs: alwaysActiveSubs,
                        uploadedSlotKeys: uploadedSlotKeys,
                        accent: accent,
                      ),
                      if (selectedRowsByCategory.isNotEmpty)
                        const SizedBox(height: 10),
                    ],
                    ..._buildCategorySections(
                      context: context,
                      categories: categories,
                      rowsByCategory: selectedRowsByCategory,
                      uploadedSlotKeys: uploadedSlotKeys,
                      accent: accent,
                    ),
                  ],
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return column;
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LeesneelBackground(),
          LeesneelContentInset(child: column),
        ],
      ),
    );
  }

  Map<String, List<AthleteScheduleRow>> _groupRowsByCategory(
    List<AthleteScheduleRow> rows,
    List<DepositCategory> categories,
  ) {
    final grouped = <String, List<AthleteScheduleRow>>{};
    for (final c in categories) {
      grouped[c.id] = <AthleteScheduleRow>[];
    }
    for (final row in rows) {
      final resolvedCategoryId = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: row.event.categoryId,
        subcategoryTitle: row.event.subcategoryTitle,
      );
      (grouped[resolvedCategoryId] ??= <AthleteScheduleRow>[]).add(row);
    }
    grouped.removeWhere((_, value) => value.isEmpty);
    return grouped;
  }

  List<Widget> _buildCategorySections({
    required BuildContext context,
    required List<DepositCategory> categories,
    required Map<String, List<AthleteScheduleRow>> rowsByCategory,
    required Set<String> uploadedSlotKeys,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    if (rowsByCategory.isEmpty) return const [];
    final sections = <Widget>[];
    sections.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'По календарю',
          style: theme.textTheme.titleSmall?.copyWith(
            color: Colors.white.withOpacity(0.85),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    final entries = rowsByCategory.entries.toList();
    for (var sectionIndex = 0; sectionIndex < entries.length; sectionIndex++) {
      final entry = entries[sectionIndex];
      final categoryId = entry.key;
      final categoryRows = entry.value;
      final icon = depositCategoryIcon(categories, categoryId);
      final categoryTitle = depositCategoryTitle(categories, categoryId);

      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Colors.white.withOpacity(0.7)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  categoryTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${categoryRows.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      for (final row in categoryRows) {
        final e = row.event;
        final uploaded = uploadedSlotKeys.contains(
          e.scheduleSlotKey(row.dayIndex),
        );
        sections.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: uploaded
                    ? null
                    : () => showAthleteSportContributionConfirmSheet(
                        context,
                        row: row,
                        categories: categories,
                        onContributionConfirmed: () {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!context.mounted) return;
                            showContributionSuccessCelebration(
                              context,
                              companionAssetPath:
                                  AthleteSportEventsPage.companionAssetPath(
                                    widget.companionId,
                                  ),
                            );
                          });
                        },
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.subcategoryTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${kAthleteScheduleDayLabels[row.dayIndex]} · ${formatAthleteScheduleTime(e.hour, e.minute)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withOpacity(0.55),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _EventStatePill(uploaded: uploaded),
                          const SizedBox(height: 8),
                          Text(
                            '${e.rewardMH} МН',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent.withOpacity(0.95),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }

      if (sectionIndex != entries.length - 1) {
        sections.add(const SizedBox(height: 6));
      }
    }
    return sections;
  }

  Widget _buildAlwaysActiveSection({
    required BuildContext context,
    required List<DepositCategory> categories,
    required List<DepositSubcategory> subs,
    required Set<String> uploadedSlotKeys,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final todayDayIndex = (DateTime.now().weekday - 1).clamp(0, 6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Всегда активно',
          style: theme.textTheme.titleSmall?.copyWith(
            color: Colors.white.withOpacity(0.9),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ...subs.map((sub) {
          final row = (
            event: SafeScheduleEvent(
              dayIndices: [todayDayIndex],
              categoryId: widget.categoryId,
              subcategoryTitle: sub.title,
              hour: 0,
              minute: 0,
              rewardMH: sub.costMH,
            ),
            dayIndex: todayDayIndex,
          );
          final uploaded = uploadedSlotKeys.contains(
            row.event.scheduleSlotKey(row.dayIndex),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: uploaded
                    ? null
                    : () => showAthleteSportContributionConfirmSheet(
                        context,
                        row: row,
                        categories: categories,
                        onContributionConfirmed: () {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!context.mounted) return;
                            showContributionSuccessCelebration(
                              context,
                              companionAssetPath:
                                  AthleteSportEventsPage.companionAssetPath(
                                    widget.companionId,
                                  ),
                            );
                          });
                        },
                      ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          sub.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _EventStatePill(uploaded: uploaded),
                      const SizedBox(width: 10),
                      Text(
                        '${sub.costMH} МН',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: accent.withOpacity(0.95),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Map<String, List<AthleteScheduleRow>> _selectedRowsByCategory(
    Map<String, List<AthleteScheduleRow>> rowsByCategory,
  ) {
    final selected = _selectedCategoryId;
    if (selected == null) return rowsByCategory;
    final rows = rowsByCategory[selected];
    if (rows == null || rows.isEmpty) {
      _selectedCategoryId = null;
      return rowsByCategory;
    }
    return {selected: rows};
  }

  Widget _buildCategoryFilterChips({
    required BuildContext context,
    required List<DepositCategory> categories,
    required Map<String, List<AthleteScheduleRow>> rowsByCategory,
  }) {
    final chips = <Widget>[];

    chips.add(
      _CategoryFilterChip(
        label: 'Все',
        selected: _selectedCategoryId == null,
        onTap: () => setState(() => _selectedCategoryId = null),
      ),
    );

    for (final c in categories) {
      final count = rowsByCategory[c.id]?.length ?? 0;
      if (count == 0) continue;
      chips.add(
        _CategoryFilterChip(
          label: '${c.title} ($count)',
          selected: _selectedCategoryId == c.id,
          onTap: () => setState(() => _selectedCategoryId = c.id),
        ),
      );
    }

    for (final entry in rowsByCategory.entries) {
      final existsInCategories = categories.any((c) => c.id == entry.key);
      if (existsInCategories) continue;
      chips.add(
        _CategoryFilterChip(
          label:
              '${depositCategoryTitle(categories, entry.key)} (${entry.value.length})',
          selected: _selectedCategoryId == entry.key,
          onTap: () => setState(() => _selectedCategoryId = entry.key),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i != 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      ),
    );
  }
}

class _EventStatePill extends StatelessWidget {
  const _EventStatePill({required this.uploaded});

  final bool uploaded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = uploaded ? const Color(0xFFFBBF24) : const Color(0xFF60A5FA);
    final bg = uploaded ? const Color(0xFF3A2F18) : const Color(0xFF11253C);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        uploaded ? 'На аудите' : 'Подтвердить',
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  const _CategoryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: selected
              ? const Color(0xFF0D1016)
              : Colors.white.withOpacity(0.8),
          fontWeight: FontWeight.w600,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: theme.colorScheme.primary,
      backgroundColor: Colors.white.withOpacity(0.08),
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary.withOpacity(0.9)
            : Colors.white.withOpacity(0.15),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
    );
  }
}
