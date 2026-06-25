import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../theme/leesneel_layout.dart';
import 'athlete_neil_academy_page.dart';
import 'athlete_sport_events_page.dart';
import 'deposit_cost_sheet.dart';
import 'kpi_diary_parent_screen.dart';
import 'regulator_neil_academy_page.dart';
import 'schedule_config_sheet.dart';

/// Стеклянная карточка с размытием фона (glassmorphism).
class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.child,
    this.borderRadius,
    this.border,
    this.padding,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  static const _blurSigma = 10.0;
  static const _glassColor = Color(0x0DFFFFFF); // ~5% white

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(16);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _glassColor,
            borderRadius: radius,
            border: border ?? Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Контент вкладки «Сейф»: текущий уровень вкладов чемпиона (дашборд родителя).
/// Хедер с «Академия Нила» отображается в [MainScreen].
class SafeTabContent extends StatefulWidget {
  const SafeTabContent({
    super.key,
    required this.companionId,
    required this.isRegulator,
    this.highlightPro = false,
  });

  final String companionId;
  final bool isRegulator;
  final bool highlightPro;

  @override
  State<SafeTabContent> createState() => _SafeTabContentState();
}

class _SafeTabContentState extends State<SafeTabContent> {
  /// Открытая категория вклада ([DepositCategory.id]); `null` — обзор сейфа.
  String? _openCategoryId;

  static const _green = Color(0xFF16FF76);
  static const _badgeNeeded = Color(0xFFC4A77D);
  static const _smartContractAccent = Color(0xFF2563EB);

  late final PageController _contractsPageController;
  int _contractPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _contractsPageController = PageController(viewportFraction: 0.86);
  }

  @override
  void dispose() {
    _contractsPageController.dispose();
    super.dispose();
  }

  void _openNeilAcademy(BuildContext context) {
    final profile = context.read<UserProvider>().profile;
    if (profile == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => profile.isAthlete
            ? AthleteNeilAcademyPage(
                displayName: profile.displayName,
                companionId: profile.companionId,
              )
            : RegulatorNeilAcademyPage(
                displayName: profile.displayName,
                companionId: profile.companionId,
              ),
      ),
    );
  }

  List<DepositCategory> _categoriesForChampion(SafeDashboardData data) {
    return data.depositCategories.isNotEmpty
        ? data.depositCategories
        : defaultDepositCategories;
  }

  bool _isDepositCategoryUnlocked(SafeDashboardData data, String categoryId) {
    if (!data.hasContributionCostSetup) return false;
    final cat = _categoriesForChampion(data)
        .cast<DepositCategory?>()
        .firstWhere((c) => c?.id == categoryId, orElse: () => null);
    if (cat == null) return false;
    return cat.subcategories.any((s) => s.active);
  }

  static String _companionAssetPath(String id) {
    switch (id) {
      case 'nilli':
        return 'assets/img/companion_nilli.jpg';
      case 'neil':
      default:
        return 'assets/img/companion_neil.jpg';
    }
  }

  /// Высота слота карусели: по содержимому карточки (без лишнего воздуха под полосой).
  static double _smartContractCarouselViewportHeight(SafeDashboardData data) {
    final withProPill = data.proPercent >= 0.8;
    return withProPill ? 176 : 146;
  }

  void _clampContractPageIndex(SafeDashboardData data) {
    final n = data.smartContracts.length;
    if (n == 0) return;
    final maxIdx = n - 1;
    if (_contractPageIndex <= maxIdx) return;
    _contractPageIndex = maxIdx;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_contractsPageController.hasClients) {
        _contractsPageController.jumpToPage(_contractPageIndex);
      }
    });
  }

  void _goToPrevContract(int total) {
    if (total < 2 || !_contractsPageController.hasClients) return;
    final page = _contractsPageController.page ?? _contractPageIndex.toDouble();
    final i = page.round();
    if (i <= 0) return;
    _contractsPageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToNextContract(int total) {
    if (total < 2 || !_contractsPageController.hasClients) return;
    final page = _contractsPageController.page ?? _contractPageIndex.toDouble();
    final i = page.round();
    if (i >= total - 1) return;
    _contractsPageController.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safe = context.watch<SafeProvider>();
    if (safe.loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: CircularProgressIndicator(color: Color(0xFF16FF76)),
        ),
      );
    }
    final data = safe.data;
    _clampContractPageIndex(data);
    final openId = _openCategoryId;
    if (openId != null && !widget.isRegulator && !data.hasContributionCostSetup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _openCategoryId == openId) {
          setState(() => _openCategoryId = null);
        }
      });
    }
    if (openId != null &&
        (widget.isRegulator || data.hasContributionCostSetup)) {
      return AthleteSportEventsPage(
        companionId: widget.companionId,
        categoryId: openId,
        embedded: true,
        onEmbeddedBack: () => setState(() => _openCategoryId = null),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(theme, data),
          const SizedBox(height: 24),
          _buildPartnerBlock(context, theme),
          const SizedBox(height: 24),
          if (!widget.isRegulator) ...[
            _buildChampionDepositButtons(context, theme, data),
            const SizedBox(height: 16),
          ],
          if (widget.isRegulator) ...[
            _buildTilesGrid(context, theme, data),
            const SizedBox(height: 24),
          ],
          _buildSmartContractSection(context, theme, data),
          if (widget.isRegulator && data.kpiSkills.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildKpiDashboardSection(context, theme, data),
          ],
        ],
      ),
    );
  }

  Widget _buildKpiDashboardSection(
      BuildContext context, ThemeData theme, SafeDashboardData data) {
    final green = theme.colorScheme.primary;
    final firstSkill = data.kpiSkills.first;
    final firstStreak = data.kpiStreaks
        .where((s) => s.skillId == firstSkill.id)
        .firstOrNull;
    final firstGoal = data.kpiGoals
        .where((g) => g.skillId == firstSkill.id && g.isActive)
        .firstOrNull;
    final lastEntry = data.kpiEntries
        .where((e) => e.skillId == firstSkill.id)
        .fold<_KpiEntryRef?>(
          null,
          (prev, e) => prev == null || e.createdAt.isAfter(prev.dt)
              ? _KpiEntryRef(e.value, e.createdAt, e.achievedGoal)
              : prev,
        );

    return GestureDetector(
      onTap: () {
        final safe = context.read<SafeProvider>();
        final profile = context.read<UserProvider>().profile;
        if (profile == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KpiDiaryParentScreen(safe: safe, profile: profile),
          ),
        );
      },
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.show_chart_rounded, color: green, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KPI-Дневник',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        firstSkill.name,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
                if (firstStreak != null && firstGoal != null && firstStreak.currentCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            color: green, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          '${firstStreak.currentCount}/${firstGoal.streakLength}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.25), size: 18),
              ],
            ),
            if (lastEntry != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    lastEntry.achieved
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: lastEntry.achieved ? green : Colors.grey,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Последняя запись: ${_fmtVal(lastEntry.value, firstSkill.unit)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(lastEntry.dt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'Атлет ещё не добавил записей',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _fmtVal(double v, String unit) {
    final num = v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
    return '$num $unit';
  }

  static String _formatDate(DateTime dt) =>
      '${dt.day}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  Widget _buildHeader(ThemeData theme, SafeDashboardData data) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final lastApproved = _parseIsoDate(data.lastApprovedContributionDateIso);
    final daysSinceLastApproved = lastApproved == null
        ? null
        : todayDate.difference(lastApproved).inDays;
    final streakDimmed = data.streakDays <= 0 || daysSinceLastApproved == 2;
    final proDimmed = daysSinceLastApproved == 2;
    final proClamped = data.proPercent.clamp(0.0, 1.0);
    final proPercentText = '${(proClamped * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ТЕКУЩИЙ УРОВЕНЬ ВКЛАДОВ ЧЕМПИОНА',
          style: theme.textTheme.titleSmall?.copyWith(
            color: Colors.white.withOpacity(0.7),
            letterSpacing: 0.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Баланс — левая треть
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${data.balanceNc}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: _green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'NC',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _green.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Монет Нила',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            // Серия вкладов (огонёк и N дней) — по центру
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: streakDimmed
                          ? Colors.white.withOpacity(0.35)
                          : const Color(0xFFFF8A3C),
                      size: 28,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${data.streakDays}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: streakDimmed
                            ? Colors.white.withOpacity(0.45)
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'дней',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: streakDimmed
                            ? Colors.white.withOpacity(0.35)
                            : Colors.white.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Круговой прогресс PRO — правая треть
            Expanded(
              child: DecoratedBox(
                decoration: widget.highlightPro
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFFC107).withOpacity(0.85),
                          width: 1.5,
                        ),
                      )
                    : const BoxDecoration(),
                child: Padding(
                  padding: EdgeInsets.all(widget.highlightPro ? 6 : 0),
                  child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: CustomPaint(
                      painter: _CircleProgressPainter(
                        progress: proClamped,
                        filledColor: proDimmed
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFFFFC107),
                        backgroundColor: proDimmed
                            ? Colors.white.withOpacity(0.08)
                            : Colors.white.withOpacity(0.15),
                      ),
                      child: Center(
                        child: Text(
                          proPercentText,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: proDimmed
                                ? Colors.white.withOpacity(0.6)
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'PRO',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: proDimmed
                          ? Colors.white.withOpacity(0.45)
                          : Colors.white.withOpacity(0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static DateTime? _parseIsoDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  Widget _buildPartnerBlock(BuildContext context, ThemeData theme) {
    return _GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              _companionAssetPath(widget.companionId),
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CircleAvatar(
                radius: 28,
                backgroundColor: _green.withOpacity(0.2),
                child: Icon(
                  Icons.person_rounded,
                  color: _green,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  height: 1.35,
                ),
                children: [
                  const TextSpan(
                    text: 'Партнёр, если есть вопросы — посмотри раздел ',
                  ),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => _openNeilAcademy(context),
                        child: Text(
                          '«${CompanionCopy.academyTitle(widget.companionId)}»',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _green,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      size: 16,
                      color: _green,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTilesGrid(
    BuildContext context,
    ThemeData theme,
    SafeDashboardData data,
  ) {
    final showRegulatorSetupTiles = widget.isRegulator;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.45,
      children: [
        if (showRegulatorSetupTiles)
          _DashboardTile(
            icon: Icons.settings_rounded,
            title: 'Настроить стоимость вкладов',
            subtitle: data.hasContributionCostSetup
                ? 'Изменить цены'
                : 'Установите цены',
            borderColor: _green,
            badge: data.hasContributionCostSetup ? null : 'Нужно',
            badgeColor: _badgeNeeded,
            onTap: () => _openContributionCost(context),
          ),
        if (showRegulatorSetupTiles && data.hasContributionCostSetup)
          _DashboardTile(
            icon: Icons.calendar_month_rounded,
            title: 'Управление графиком',
            subtitle: 'Составьте план',
            borderColor: const Color(0xFF2563EB),
            badge: data.scheduleConfigured ? null : 'Нужно',
            badgeColor: _badgeNeeded,
            onTap: () => _openScheduleConfig(context),
          ),
        _DashboardTile(
          icon: Icons.description_outlined,
          title: 'Конструктор контрактов',
          subtitle: data.contractsCount > 0
              ? '${data.contractsCount}'
              : '(Нет)',
          borderColor: _green,
          onTap: () {
            context.read<BottomNavProvider>().currentIndex = 3;
          },
        ),
        _DashboardTile(
          icon: Icons.assignment_outlined,
          title: 'Ожидающие вклады',
          subtitle: data.pendingDepositsCount > 0
              ? '${data.pendingDepositsCount} на проверке'
              : '(Нет)',
          borderColor: const Color(0xFFEF4444),
          countBadge: data.pendingDepositsCount > 0
              ? data.pendingDepositsCount
              : null,
          onTap: () {
            context.read<BottomNavProvider>().currentIndex = 2;
          },
        ),
      ],
    );
  }

  Widget _buildChampionDepositButtons(
    BuildContext context,
    ThemeData theme,
    SafeDashboardData data,
  ) {
    final cats = _categoriesForChampion(data);
    final costReady = data.hasContributionCostSetup;

    Widget buildButton(DepositCategory cat) {
      final unlocked =
          costReady && _isDepositCategoryUnlocked(data, cat.id);
      return _DepositTypeButton(
        icon: cat.icon,
        title: cat.title,
        accentColor: depositCategorySafeAccentColor(cat.id),
        enabled: unlocked,
        onTap: () => _onChampionCategoryTap(context, data, cat.id),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < cats.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: buildButton(cats[i])),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < cats.length
                    ? buildButton(cats[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _onChampionCategoryTap(
    BuildContext context,
    SafeDashboardData data,
    String categoryId,
  ) {
    if (!data.hasContributionCostSetup) {
      _showContributionCostNotConfiguredDialog(context);
      return;
    }
    if (!_isDepositCategoryUnlocked(data, categoryId)) {
      final cats = _categoriesForChampion(data);
      _showDepositLockedDialog(
        context,
        depositTitle: championSafeDepositButtonLabelForId(cats, categoryId),
      );
      return;
    }
    setState(() => _openCategoryId = categoryId);
  }

  void _showContributionCostNotConfiguredDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF0B1020),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              24,
              LeesneelLayout.gutter,
              18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0xFF241E18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFB38649).withOpacity(0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFB38649),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Вклады пока недоступны',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Попроси Регулятора (родителя) открыть «Настроить стоимость вкладов» и нажать «Сохранить». После этого ты сможешь выбирать вклады.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withOpacity(0.72),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.white.withOpacity(0.22)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Понятно',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDepositLockedDialog(
    BuildContext context, {
    required String depositTitle,
  }) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF0B1020),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              24,
              LeesneelLayout.gutter,
              18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0xFF241E18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFB38649).withOpacity(0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFB38649),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  depositTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Этот тип вкладов пока заблокирован. Обратись к Регулятору (родителю), чтобы он включил эту категорию в настройках стоимости вкладов.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withOpacity(0.72),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.white.withOpacity(0.22)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Понятно',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openContributionCost(BuildContext context) {
    final nav = context.read<BottomNavProvider>();
    showDepositCostSheet(context, onSaved: () => nav.currentIndex = 1);
  }

  void _openScheduleConfig(BuildContext context) {
    final safe = context.read<SafeProvider>();
    showScheduleConfigSheet(
      context,
      safeProvider: safe,
      onSaved: () => safe.setScheduleConfigured(true),
    );
  }

  Widget _smartContractsCountBadge(ThemeData theme, int count) {
    return Container(
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _smartContractAccent,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        '$count',
        style: theme.textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _contractCarouselArrow({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.08),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Icon(icon, color: Colors.white.withOpacity(0.9), size: 22),
        ),
      ),
    );
  }

  Widget _buildSmartContractSection(
    BuildContext context,
    ThemeData theme,
    SafeDashboardData data,
  ) {
    if (data.smartContracts.isEmpty) {
      // Пустое состояние: призыв создать первый смарт-контракт
      return _GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _smartContractAccent.withOpacity(0.2),
          width: 1,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_rounded,
                    color: Colors.white70,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Смарт-контракты',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _smartContractsCountBadge(theme, 0),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Создай первый контракт для своего Чемпиона, на который он будет вносить вклады за которые ты готов платить Монеты Нила',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.7),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: _GlassCard(
                padding: EdgeInsets.zero,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.35),
                  width: 1,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      context.read<BottomNavProvider>().currentIndex = 3;
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Перейти на Рынок',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    final contracts = data.smartContracts;
    final n = contracts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Смарт-контракты',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 10),
            _smartContractsCountBadge(theme, n),
            const Spacer(),
            if (n > 1) ...[
              _contractCarouselArrow(
                icon: Icons.chevron_left_rounded,
                onTap: () => _goToPrevContract(n),
              ),
              const SizedBox(width: 8),
              _contractCarouselArrow(
                icon: Icons.chevron_right_rounded,
                onTap: () => _goToNextContract(n),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _smartContractCarouselViewportHeight(data),
          child: PageView.builder(
            controller: _contractsPageController,
            padEnds: false,
            itemCount: n,
            onPageChanged: (i) => setState(() => _contractPageIndex = i),
            itemBuilder: (context, index) {
              return Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _buildSmartContractCard(
                    theme,
                    contracts[index],
                    data,
                    _smartContractAccent,
                  ),
                ),
              );
            },
          ),
        ),
        if (n > 1) ...[
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(n, (i) {
              final active = i == _contractPageIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: active ? 26 : 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: active
                      ? _smartContractAccent
                      : Colors.white.withOpacity(0.22),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _smartContractEmojiTile(
    SmartContractGoal contract,
    double size,
    BorderRadius radius,
  ) {
    final emoji =
        (contract.sportEmoji != null && contract.sportEmoji!.isNotEmpty)
        ? contract.sportEmoji!
        : '🎯';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: radius,
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.52)),
    );
  }

  Widget _smartContractLeadIcon(SmartContractGoal contract, {double size = 40}) {
    final radius = BorderRadius.circular(10);
    final path = contract.imagePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: radius,
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                _smartContractEmojiTile(contract, size, radius),
          ),
        );
      }
    }
    return _smartContractEmojiTile(contract, size, radius);
  }

  Widget _goalGradientProgressBar(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.white.withOpacity(0.12)),
            LayoutBuilder(
              builder: (context, c) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: c.maxWidth * p,
                    height: 8,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_smartContractAccent, _green],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartContractCard(
    ThemeData theme,
    SmartContractGoal contract,
    SafeDashboardData dashboard,
    Color accent,
  ) {
    final balanceNc = dashboard.balanceNc;
    final progress = contract.progressFromBalanceNc(balanceNc);
    final progressPercent = contract.progressPercentFromBalanceNc(balanceNc);
    final monoStyle = theme.textTheme.labelMedium?.copyWith(
      color: Colors.white.withOpacity(0.62),
      fontFamily: 'monospace',
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return _GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: accent.withOpacity(0.2), width: 1),
      child: Stack(
        fit: StackFit.loose,
        alignment: Alignment.topLeft,
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    accent.withOpacity(0.06),
                    accent.withOpacity(0.02),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _smartContractLeadIcon(contract, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Цель',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: Colors.white.withOpacity(0.5),
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            contract.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$progressPercent%',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.trending_up_rounded,
                          size: 18,
                          color: accent,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _goalGradientProgressBar(progress),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$balanceNc МН', style: monoStyle),
                    Text('${contract.targetCoins} МН', style: monoStyle),
                  ],
                ),
                if (dashboard.proPercent >= 0.8) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withOpacity(0.35)),
                    ),
                    child: Text(
                      dashboard.proPercent >= 0.9
                          ? 'Бонус к вкладу +25%'
                          : 'Скидка на рынке 25%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withOpacity(0.92),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleProgressPainter extends CustomPainter {
  _CircleProgressPainter({
    required this.progress,
    required this.filledColor,
    required this.backgroundColor,
  });

  final double progress;
  final Color filledColor;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final strokeWidth = 4.0;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final fillPaint = Paint()
      ..color = filledColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircleProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.borderColor,
    this.badge,
    this.badgeColor,
    this.countBadge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color borderColor;
  final String? badge;
  final Color? badgeColor;
  final int? countBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: borderColor.withOpacity(0.22), width: 1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                borderColor.withOpacity(0.07),
                borderColor.withOpacity(0.02),
                Colors.transparent,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: borderColor.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: borderColor, size: 18),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null && badgeColor != null)
                Positioned(
                  top: -1,
                  right: -1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withOpacity(0.7),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      badge!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFFFCD34D),
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              if (countBadge != null)
                Positioned(
                  top: -1,
                  right: -1,
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFDC2626).withOpacity(0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      '$countBadge',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DepositTypeButton extends StatelessWidget {
  const _DepositTypeButton({
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.onTap,
    this.caption = 'Вклад',
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String caption;
  final Color accentColor;
  final VoidCallback onTap;
  final bool enabled;

  static const _pillRadius = 50.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = enabled ? accentColor : accentColor.withOpacity(0.45);
    final radius = BorderRadius.circular(_pillRadius);

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.22),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Material(
              color: const Color(0x0DFFFFFF),
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                splashColor: accent.withOpacity(0.14),
                highlightColor: accent.withOpacity(0.08),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: accent.withOpacity(0.3), width: 1),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        accent.withOpacity(0.16),
                        accent.withOpacity(0.07),
                        accent.withOpacity(0.03),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 22,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.14),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: accent.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                enabled ? icon : Icons.lock_outline_rounded,
                                color: accent,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    caption,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      height: 1.0,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    title,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      height: 1.12,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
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
          ),
        ),
      ),
    );
  }
}

class _KpiEntryRef {
  const _KpiEntryRef(this.value, this.dt, this.achieved);

  final double value;
  final DateTime dt;
  final bool achieved;
}
