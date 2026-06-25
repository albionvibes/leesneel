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
    final freeSubs = category == null
        ? const <DepositSubcategory>[]
        : category.subcategories.where((s) => s.active).toList();

    final screenTitle = championSafeDepositButtonLabelForId(
      categories,
      widget.categoryId,
    );
    final mascotHint = freeSubs.isEmpty
        ? 'В категории «$screenTitle» пока нет вкладов. Попроси регулятора настроить стоимость вкладов.'
        : widget.categoryId == 'champion_behavior'
            ? 'Регулятор открыл доступ к начислению Монет Нила за соблюдение Кодекса Чемпиона. Вовремя лечь в кровать и выбрать правильную еду — это выбор реального тигра, который метит в профи 💪🐯.'
            : widget.categoryId == 'sports_iq'
                ? 'Мощный интеллект — твой главный чит-код. Владей информацией и наполняй свой Сейф монетами за острый ум! Просто царь во дворца, который забирает свое за счет четкой логики и знаний'
                : widget.categoryId == 'special_project'
                    ? 'Спецпроект - это твоя прибыль из воздуха! Наведи порядок в норе, разнеси домашку и помоги команде (семье). Будь машиной, которая конвертирует суету в капитал!'
                    : 'Регулятор (родитель) разрешил тебе зарабатывать Монеты Нила за вклад твоих спортивных усилий. Спорт делает тебя капитальным красавчиком и качает твой личный капитал!';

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
        const SizedBox(height: 10),
        Expanded(
          child: freeSubs.isEmpty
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
                    _buildFreeContributionsSection(
                      context: context,
                      categories: categories,
                      subs: freeSubs,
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

  Widget _buildFreeContributionsSection({
    required BuildContext context,
    required List<DepositCategory> categories,
    required List<DepositSubcategory> subs,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final todayDayIndex = (DateTime.now().weekday - 1).clamp(0, 6);
    final icon = depositCategoryIcon(categories, widget.categoryId);
    final categoryTitle = depositCategoryTitle(categories, widget.categoryId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  '${subs.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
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
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => showAthleteSportContributionConfirmSheet(
                  context,
                  row: row,
                  categories: categories,
                  athleteCompanionId: widget.companionId,
                  onContributionConfirmed: () {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!context.mounted) return;
                      showContributionSuccessCelebration(
                        context,
                        companionAssetPath: AthleteSportEventsPage.companionAssetPath(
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _EventStatePill(),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 98,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Потенциальная\nнаграда',
                              maxLines: 2,
                              textAlign: TextAlign.right,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withOpacity(0.6),
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${sub.costMH} МН',
                              textAlign: TextAlign.right,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: accent.withOpacity(0.95),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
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
}

class _EventStatePill extends StatelessWidget {
  const _EventStatePill();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const color = Color(0xFF60A5FA);
    const bg = Color(0xFF11253C);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        'Сделать вклад',
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

