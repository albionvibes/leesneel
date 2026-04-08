import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../models/contract_draft.dart';
import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/chart_schedule_view.dart';
import '../widgets/glass_card.dart';
import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';
import 'deposit_cost_sheet.dart';
import 'new_contract_sheet.dart';
import 'schedule_config_sheet.dart';
import 'parent_dashboard_page.dart';
import 'role_selection_page.dart';

/// Главный экран приложения — Рынок наград (показывается после онбординга).
/// Индекс вкладки хранится в [BottomNavProvider].
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<UserProvider>();
    final profile = user.profile;
    // После signOut() profile становится null — сразу показываем экран входа, без чёрного кадра.
    if (profile == null) {
      return const RoleSelectionPage();
    }
    final green = theme.colorScheme.primary;
    final nav = context.watch<BottomNavProvider>();
    final selectedIndex = nav.currentIndex;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LeesneelBackground(),
          LeesneelContentInset(
            bottom: 25,
            child: Column(
              children: [
                // Верхняя панель: только не на вкладке Сейф
                if (selectedIndex != 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _HeaderChip(
                          icon: Icons.school_rounded,
                          label: 'Академия Нила',
                          onTap: () {},
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined),
                          color: Colors.white,
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                // Контент выбранной вкладки
                Expanded(
                  child: IndexedStack(
                    index: selectedIndex,
                    children: [
                      SafeTabContent(
                        companionId: profile.companionId,
                        isRegulator: profile.isRegulator,
                      ),
                      _buildChartTab(context, theme, green, profile),
                      _buildAuditTab(context, theme, green, profile),
                      _buildMarketTab(context, theme, green, profile),
                      _buildProfileTab(context, theme, green, profile),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: selectedIndex,
        backgroundColor: theme.scaffoldBackgroundColor,
        color: const Color(0xFF0F1642),
        buttonBackgroundColor: const Color(0xFF1a2749),
        animationCurve: Curves.easeOutCubic,
        animationDuration: const Duration(milliseconds: 300),
        onTap: (index) => nav.currentIndex = index,
        items: _buildNavBarItems(theme, selectedIndex, profile),
      ),
    );
  }

  static const _navIcons = [
    Icons.savings_outlined, // Сейф — копилка/накопления
    Icons
        .show_chart_outlined, // вкладка 1: у регулятора — график; у атлета — календарь
    Icons.fact_check_outlined, // Аудит — проверка
    Icons.store_outlined, // Рынок — магазин/торговля
    Icons.person_outline_rounded, // Профиль
  ];

  List<Widget> _buildNavBarItems(
    ThemeData theme,
    int selectedIndex,
    UserProfile profile,
  ) {
    final navLabels = <String>[
      'Сейф',
      profile.isRegulator ? 'График' : 'Календарь',
      'Аудит',
      'Рынок',
      'Профиль',
    ];
    const iconSize = 28.0;
    final inactiveColor = Colors.white.withOpacity(0.5);
    final activeColor = const Color(0xFF16FF76);
    final inactiveLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: inactiveColor,
      fontSize: 10,
    );
    final activeLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: activeColor,
      fontSize: 10,
    );
    return List.generate(5, (index) {
      final isActive = selectedIndex == index;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: isActive ? 4 : 0),
            Icon(
              index == 1
                  ? (profile.isRegulator
                        ? Icons.show_chart_outlined
                        : Icons.calendar_month_rounded)
                  : _navIcons[index],
              size: iconSize,
              color: isActive ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 2),
            Padding(
              padding: EdgeInsets.only(top: isActive ? 6 : 0),
              child: Text(
                navLabels[index],
                style: isActive ? activeLabelStyle : inactiveLabelStyle,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ),
          ],
        ),
      );
    });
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

  Widget _buildChartTab(
    BuildContext context,
    ThemeData theme,
    Color green,
    UserProfile profile,
  ) {
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final costConfigured = data.hasContributionCostSetup;
    final scheduleEvents = data.scheduleEvents;
    final scheduleConfigured = scheduleEvents.isNotEmpty;
    final companionAsset = _companionAssetPath(profile.companionId);
    final canConfigure = profile.isRegulator;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            canConfigure
                ? 'Календарь вкладов чемпиона'
                : 'Твоё расписание вкладов',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          if (!costConfigured) ...[
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(40),
                    child: Image.asset(
                      companionAsset,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        canConfigure
                            ? 'Регулятор, сначала установи базовую стоимость вкладов, чтобы я знал, как оценивать дисциплину!'
                            : 'Здесь появится твоё расписание вкладов, когда Регулятор настроит награды и календарь. Заполнять ничего не нужно — только следовать плану.',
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
            const SizedBox(height: 24),
            if (canConfigure)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final nav = context.read<BottomNavProvider>();
                    showDepositCostSheet(
                      context,
                      onSaved: () => nav.currentIndex = 1,
                    );
                  },
                  icon: Icon(Icons.settings_rounded, size: 20, color: green),
                  label: Text(
                    'Настроить стоимость вкладов',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: green.withOpacity(0.12),
                    foregroundColor: green,
                    side: BorderSide(color: green.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            if (canConfigure) const SizedBox(height: 12),
          ],
          if (costConfigured && canConfigure) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  showScheduleConfigSheet(
                    context,
                    safeProvider: safe,
                    onSaved: () => safe.setScheduleConfigured(true),
                  );
                },
                icon: Icon(
                  Icons.calendar_month_rounded,
                  size: 20,
                  color: green,
                ),
                label: Text(
                  scheduleConfigured
                      ? 'Редактировать график вкладов'
                      : 'Создать график вкладов',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: green.withOpacity(0.12),
                  foregroundColor: green,
                  side: BorderSide(color: green.withOpacity(0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          if (scheduleEvents.isNotEmpty) ...[
            const SizedBox(height: 14),
            ChartScheduleView(
              green: green,
              events: scheduleEvents,
              categories: data.depositCategories.isNotEmpty
                  ? data.depositCategories
                  : defaultDepositCategories,
              photoUploadedSlotKeys: data.scheduleSlotPhotoUploadedKeys.toSet(),
              showParentDelete: canConfigure,
              onDeleteSlot: (event, dayIndex) => context
                  .read<SafeProvider>()
                  .removeScheduleDayFromEvent(event, dayIndex),
            ),
          ] else if (!canConfigure && costConfigured) ...[
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(40),
                    child: Image.asset(
                      companionAsset,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => CircleAvatar(
                        radius: 40,
                        backgroundColor: green.withOpacity(0.2),
                        child: Icon(
                          Icons.person_rounded,
                          color: green,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Регулятор ещё не составил расписание. Как только сделает — здесь появятся твои вклады по дням.',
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
          ],
        ],
      ),
    );
  }

  Widget _buildPlaceholderTab(ThemeData theme, String name) {
    return Center(
      child: Text(
        name,
        style: theme.textTheme.titleMedium?.copyWith(
          color: Colors.white.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildProfileTab(
    BuildContext context,
    ThemeData theme,
    Color green,
    UserProfile profile,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Профиль',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          // Карточка профиля
          Material(
            color: const Color(0xFF0D1016),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            (profile.isAthlete
                                    ? const Color(0xFF2563EB)
                                    : green)
                                .withOpacity(0.2),
                        child: Icon(
                          profile.isAthlete
                              ? Icons.bolt_rounded
                              : Icons.shield_outlined,
                          color: profile.isAthlete
                              ? const Color(0xFF2563EB)
                              : green,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.displayName.isNotEmpty
                                  ? profile.displayName
                                  : 'Пользователь',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile.roleTitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.64),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (profile.isAthlete) ...[
            OutlinedButton.icon(
              onPressed: () => _onResetAthleteSafe(context),
              icon: const Icon(Icons.restart_alt_rounded, size: 20),
              label: const Text('Сбросить данные сейфа'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFCA5A5),
                side: BorderSide(
                  color: const Color(0xFFEF4444).withOpacity(0.5),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Кнопка «Выйти»
          OutlinedButton.icon(
            onPressed: () => context.read<UserProvider>().signOut(),
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text('Выйти'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: BorderSide(color: Colors.white.withOpacity(0.3)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketTab(
    BuildContext context,
    ThemeData theme,
    Color green,
    UserProfile profile,
  ) {
    final isAthlete = profile.isAthlete;
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final marketBalance = data.balanceNc;
    final hasMarketDiscount = data.proPercent >= 0.8;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Рынок наград',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text.rich(
                TextSpan(
                  text: 'Баланс: ',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.64),
                  ),
                  children: [
                    TextSpan(
                      text: '$marketBalance МН',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GlassCard(
            borderRadius: BorderRadius.circular(18),
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => _onCreateOrRequestContract(context, profile),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color:
                              (isAthlete
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFF16FF76))
                                  .withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isAthlete
                              ? Icons.handshake_outlined
                              : Icons.add_rounded,
                          color: isAthlete
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF16FF76),
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAthlete
                                  ? 'Запросить контракт'
                                  : 'Создать контракт',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAthlete
                                  ? 'Запросить новый контракт у Регулятора (родителя)'
                                  : 'Создать контракт на награду для Атлета (ребёнка)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.64),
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
          const SizedBox(height: 24),
          if (data.smartContracts.isNotEmpty) ...[
            Text(
              'Контракты на рынке',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < data.smartContracts.length; i++) ...[
              _buildMarketContractCard(
                context: context,
                theme: theme,
                green: green,
                profile: profile,
                contract: data.smartContracts[i],
                safe: safe,
              ),
              if (i != data.smartContracts.length - 1)
                const SizedBox(height: 10),
            ],
            const SizedBox(height: 24),
          ],
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Center(
              child: Column(
                children: [
                  Text(
                    isAthlete ? 'Добро пожаловать на Рынок!' : 'Рынок наград',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.64),
                        height: 1.4,
                      ),
                      children: isAthlete
                          ? [
                              const TextSpan(
                                text:
                                    'Запрашивай контракты на вознаграждения у родителя. Выполняй цели и получай Монеты Нила. Подробности в ',
                              ),
                              if (hasMarketDiscount)
                                TextSpan(
                                  text:
                                      '\nТвой PRO уже >= 80%: на товары рынка действует скидка 25%. ',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: green,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              TextSpan(
                                text: 'Академии Нила',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: green,
                                  height: 1.4,
                                ),
                              ),
                              const TextSpan(text: '.'),
                            ]
                          : [
                              const TextSpan(
                                text:
                                    'Создавай контракты на награды для ребёнка. Подробные инструкции в ',
                              ),
                              TextSpan(
                                text: 'Академии Нила',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: green,
                                  height: 1.4,
                                ),
                              ),
                              const TextSpan(text: '.'),
                            ],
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

  Widget _buildMarketContractCard({
    required BuildContext context,
    required ThemeData theme,
    required Color green,
    required UserProfile profile,
    required SmartContractGoal contract,
    required SafeProvider safe,
  }) {
    final isAthlete = profile.isAthlete;
    final baseCost = contract.targetCoins;
    final finalCost = safe.effectiveMarketCost(baseCost);
    final hasDiscount = safe.data.proPercent >= 0.8 && finalCost < baseCost;

    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contract.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasDiscount
                      ? '$finalCost МН (вместо $baseCost)'
                      : '$baseCost МН',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: hasDiscount ? green : Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: !isAthlete
                ? null
                : () => _onBuyContract(context, contract: contract, safe: safe),
            style: FilledButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.black,
            ),
            child: const Text('Выкупить'),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditTab(
    BuildContext context,
    ThemeData theme,
    Color green,
    UserProfile profile,
  ) {
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final uploadedSet = data.scheduleSlotPhotoUploadedKeys.toSet();
    final pendingRows = _buildPendingAuditRows(data, uploadedSet);
    final isRegulator = profile.isRegulator;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Аудит',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isRegulator
                ? 'Подтверждай вклады ребенка: только после аппрува начисляются Монеты Нила.'
                : 'Твои вклады ждут подтверждения регулятора.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.64),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 20),
          if (pendingRows.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Сейчас нет вкладов на аудите.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            )
          else
            for (var i = 0; i < pendingRows.length; i++) ...[
              _buildAuditCard(
                context: context,
                theme: theme,
                green: green,
                row: pendingRows[i],
                isRegulator: isRegulator,
                safe: safe,
              ),
              if (i != pendingRows.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildAuditCard({
    required BuildContext context,
    required ThemeData theme,
    required Color green,
    required ({SafeScheduleEvent event, int dayIndex}) row,
    required bool isRegulator,
    required SafeProvider safe,
  }) {
    final e = row.event;
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.subcategoryTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_dayLabel(row.dayIndex)} · ${_timeLabel(e.hour, e.minute)} · ${e.rewardMH} МН',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: !isRegulator
                ? null
                : () => _onApproveContribution(context, safe: safe, row: row),
            style: FilledButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.black,
            ),
            child: Text(isRegulator ? 'Аппрув' : 'На аудите'),
          ),
        ],
      ),
    );
  }

  List<({SafeScheduleEvent event, int dayIndex})> _buildPendingAuditRows(
    SafeDashboardData data,
    Set<String> uploadedSet,
  ) {
    final rows = <({SafeScheduleEvent event, int dayIndex})>[];
    for (final e in data.scheduleEvents) {
      for (final dayIndex in e.dayIndices) {
        final key = e.scheduleSlotKey(dayIndex);
        if (uploadedSet.contains(key)) {
          rows.add((event: e, dayIndex: dayIndex));
        }
      }
    }
    rows.sort((a, b) {
      final byDay = a.dayIndex.compareTo(b.dayIndex);
      if (byDay != 0) return byDay;
      final aMin = a.event.hour * 60 + a.event.minute;
      final bMin = b.event.hour * 60 + b.event.minute;
      return aMin.compareTo(bMin);
    });
    return rows;
  }

  Future<void> _onApproveContribution(
    BuildContext context, {
    required SafeProvider safe,
    required ({SafeScheduleEvent event, int dayIndex}) row,
  }) async {
    final rewarded = await safe.approveUploadedScheduleSlot(
      row.event,
      row.dayIndex,
    );
    if (!context.mounted) return;
    if (rewarded == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Вклад подтвержден. Начислено $rewarded МН.')),
    );
  }

  Future<void> _onCreateOrRequestContract(
    BuildContext context,
    UserProfile profile,
  ) async {
    final draft = await showNewContractSheet(context);
    if (draft is! ContractDraft || !context.mounted) return;
    final safe = context.read<SafeProvider>();
    if (profile.isRegulator) {
      final updated = [
        ...safe.data.smartContracts,
        SmartContractGoal(
          title: draft.rewardName,
          currentCoins: 0,
          targetCoins: draft.costCoins,
        ),
      ];
      await safe.setSmartContracts(updated);
      await safe.updateCounts(contractsCount: updated.length);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Контракт добавлен на рынок.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Запрос отправлен Регулятору.')),
    );
  }

  Future<void> _onBuyContract(
    BuildContext context, {
    required SmartContractGoal contract,
    required SafeProvider safe,
  }) async {
    final spent = await safe.spendOnMarket(contract.targetCoins);
    if (!context.mounted) return;
    if (spent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Недостаточно Монет Нила для выкупа.')),
      );
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Контракт выкуплен за $spent МН.')));
  }

  static String _dayLabel(int day) {
    const labels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    if (day < 0 || day >= labels.length) return 'День';
    return labels[day];
  }

  static String _timeLabel(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _onResetAthleteSafe(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0D1016),
        title: const Text(
          'Сбросить данные сейфа?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Будут сброшены Монеты Нила, стрик, PRO и связанные счетчики.',
          style: TextStyle(color: Colors.white.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<SafeProvider>().resetAllToDefaults();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Данные сейфа сброшены до дефолтных.')),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;

    return Material(
      color: green.withOpacity(0.2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: green, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
