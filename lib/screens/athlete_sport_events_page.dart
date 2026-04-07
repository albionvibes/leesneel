import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';
import '../widgets/glass_card.dart';
import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';
import 'athlete_sport_contribution_sheet.dart';

/// Полноэкранный список событий календаря для подтверждения вклада «Спорт».
class AthleteSportEventsPage extends StatefulWidget {
  const AthleteSportEventsPage({super.key, required this.companionId});

  final String companionId;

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
    final green = theme.colorScheme.primary;
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final categories = data.depositCategories.isNotEmpty
        ? data.depositCategories
        : defaultDepositCategories;
    final rows = buildAthleteScheduleRows(data.scheduleEvents);
    final uploadedSlotKeys = data.scheduleSlotPhotoUploadedKeys.toSet();
    final rowsByCategory = _groupRowsByCategory(rows, categories);
    final selectedRowsByCategory = _selectedRowsByCategory(rowsByCategory);
    final visibleRowsCount = selectedRowsByCategory.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );

    final mascotHint = rows.isEmpty
        ? 'Пока в календаре нет событий. Напомни регулятору настроить график вкладов — тогда здесь появятся твои задачи, и ты сможешь отправлять фото для подтверждения.'
        : 'Выбери событие, выполни его и отправь фото. После проверки получишь Монеты Нила.';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LeesneelBackground(),
          LeesneelContentInset(
            child: Column(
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
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Вклад: спорт',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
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
                          AthleteSportEventsPage.companionAssetPath(
                            widget.companionId,
                          ),
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => CircleAvatar(
                            radius: 36,
                            backgroundColor: green.withOpacity(0.2),
                            child: Icon(
                              Icons.person_rounded,
                              color: green,
                              size: 36,
                            ),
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
                const SizedBox(height: 16),
                Text(
                  rows.isEmpty
                      ? 'События'
                      : 'События в календаре ($visibleRowsCount) · категорий: ${selectedRowsByCategory.length}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white.withOpacity(0.72),
                    fontWeight: FontWeight.w600,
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
                  child: rows.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: LeesneelLayout.gutter,
                            ),
                            child: Text(
                              'График пока пустой',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: Colors.white.withOpacity(0.45),
                              ),
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 24),
                          children: _buildCategorySections(
                            context: context,
                            categories: categories,
                            rowsByCategory: selectedRowsByCategory,
                            uploadedSlotKeys: uploadedSlotKeys,
                            green: green,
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

  Map<String, List<AthleteScheduleRow>> _groupRowsByCategory(
    List<AthleteScheduleRow> rows,
    List<DepositCategory> categories,
  ) {
    final grouped = <String, List<AthleteScheduleRow>>{};
    for (final c in categories) {
      grouped[c.id] = <AthleteScheduleRow>[];
    }
    for (final row in rows) {
      (grouped[row.event.categoryId] ??= <AthleteScheduleRow>[]).add(row);
    }
    grouped.removeWhere((_, value) => value.isEmpty);
    return grouped;
  }

  List<Widget> _buildCategorySections({
    required BuildContext context,
    required List<DepositCategory> categories,
    required Map<String, List<AthleteScheduleRow>> rowsByCategory,
    required Set<String> uploadedSlotKeys,
    required Color green,
  }) {
    final theme = Theme.of(context);
    final sections = <Widget>[];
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
                              color: green.withOpacity(0.95),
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
    final theme = Theme.of(context);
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
