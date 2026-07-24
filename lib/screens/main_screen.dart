import 'dart:io';

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../data/deposit_categories.dart';
import '../models/contract_draft.dart';
import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/notification_navigation_provider.dart';
import '../providers/safe_provider.dart';
import '../config/app_environment.dart';
import '../providers/user_provider.dart';
import '../repositories/safe_repository.dart';
import '../theme/leesneel_theme.dart';
import '../widgets/dev_tools_sheet.dart';
import '../widgets/profile_invite_key_card.dart';
import '../widgets/chart_schedule_view.dart';
import '../widgets/glass_card.dart';
import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';
import 'athlete_sport_contribution_sheet.dart';
import 'deposit_cost_sheet.dart';
import 'new_contract_sheet.dart';
import 'schedule_config_sheet.dart';
import 'parent_dashboard_page.dart';
import 'role_selection_page.dart';
import 'athlete_neil_academy_page.dart';
import 'regulator_neil_academy_page.dart';

/// Результат диалога «Стоимость контракта» (кроме отмены и числа МН).
enum _ContractCostDialogResult { reject }

/// Главный экран приложения — Рынок наград (показывается после онбординга).
/// Индекс вкладки хранится в [BottomNavProvider].
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _navBarKey = GlobalKey<CurvedNavigationBarState>();
  int _lastNavIndex = -1;

  void _syncNavBar(int index) {
    if (_lastNavIndex == index) return;
    _lastNavIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navBarKey.currentState?.setPage(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<UserProvider>();
    final profile = user.profile;
    if (profile == null) {
      return const SizedBox.shrink();
    }
    final green = theme.colorScheme.primary;
    final nav = context.watch<BottomNavProvider>();
    final selectedIndex = nav.currentIndex;
    final notificationNav = context.watch<NotificationNavigationProvider>();
    _syncNavBar(selectedIndex);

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
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      _HeaderChip(
                        icon: Icons.school_rounded,
                        label: CompanionCopy.academyTitle(profile.companionId),
                        onTap: () => _openNeilAcademy(context, profile),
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
                        highlightPro: notificationNav.safeHighlightPro,
                      ),
                      _buildChartTab(
                        context,
                        theme,
                        green,
                        profile,
                        notificationNav,
                      ),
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
        key: _navBarKey,
        index: selectedIndex,
        backgroundColor: theme.scaffoldBackgroundColor,
        color: theme.colorScheme.surface,
        buttonBackgroundColor: theme.colorScheme.surfaceVariant,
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
      'Проверка',
      'Рынок',
      'Профиль',
    ];
    const iconSize = 28.0;
    final inactiveColor = theme.colorScheme.onSurface.withOpacity(0.55);
    final activeColor = theme.colorScheme.primary;
    final inactiveLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: inactiveColor,
    );
    final activeLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: activeColor,
      fontWeight: FontWeight.w600,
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
    NotificationNavigationProvider notificationNav,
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
                            ? 'Сначала укажи, сколько монет стоит каждый вклад - тренировка, сон, домашка. Займёт минуту!'
                            : 'Тут появится твой план, когда родитель его настроит. Тебе делать ничего не надо - просто следуй ему.',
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
              initialDayIndex: notificationNav.calendarDayIndex,
              highlightSlotKey: notificationNav.calendarHighlightSlotKey,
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
                        'Родитель ещё не составил план. Как составит - увидишь тут свои дни вкладов.',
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
                    crossAxisAlignment: CrossAxisAlignment.center,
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
                      ProfileInviteKeyLine(profile: profile),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (AppConfig.isDev) ...[
            OutlinedButton.icon(
              onPressed: () => showDevToolsSheet(context),
              icon: const Icon(Icons.developer_mode_rounded, size: 20),
              label: const Text('Dev: сменить аккаунт'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF16FF76),
                side: BorderSide(color: Colors.white.withOpacity(0.3)),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => _onSignOut(context),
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
    final pendingContractRequests = data.pendingContractRequests;
    final visibleContractRequests = isAthlete
        ? pendingContractRequests
        : pendingContractRequests.where((r) => r.isPending).toList();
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
                                  ? 'Договориться о награде'
                                  : 'Предложить награду',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAthlete
                                  ? 'Договорись с родителем о новой награде'
                                  : 'Предложи награду ребёнку',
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
          if (visibleContractRequests.isNotEmpty) ...[
            Text(
              isAthlete
                  ? 'Мои предложения'
                  : 'Предложения от ребёнка',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < visibleContractRequests.length; i++) ...[
              _buildContractRequestCard(
                context: context,
                theme: theme,
                green: green,
                request: visibleContractRequests[i],
                isRegulator: profile.isRegulator,
                safe: safe,
              ),
              if (i != visibleContractRequests.length - 1)
                const SizedBox(height: 10),
            ],
            const SizedBox(height: 24),
          ],
          if (data.smartContracts.isNotEmpty) ...[
            Text(
              'Награды на рынке',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white.withOpacity(0.9),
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
                contractIndex: i,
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
                              TextSpan(
                                text:
                                    'Выбирай награду, которую хочешь, и копи на неё ${CompanionCopy.coinsLabel(profile.companionId)}. Подробнее - в ',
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
                                text: CompanionCopy.academyInPrepositional(
                                  profile.companionId,
                                ),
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
                                    'Предлагай награды ребёнку. Подробнее - в ',
                              ),
                              TextSpan(
                                text: CompanionCopy.academyInPrepositional(
                                  profile.companionId,
                                ),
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
    required int contractIndex,
    required SafeProvider safe,
  }) {
    final isRegulator = profile.isRegulator;
    final isAthlete = profile.isAthlete;
    final baseCost = contract.targetCoins;
    final finalCost = safe.effectiveMarketCost(baseCost);
    final hasDiscount = safe.data.proPercent >= 0.8 && finalCost < baseCost;

    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _marketContractThumbnail(contract),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contract.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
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
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isRegulator) ...[
                    IconButton(
                      tooltip: 'Редактировать награду',
                      onPressed: () => _onEditContract(
                        context,
                        safe: safe,
                        contractIndex: contractIndex,
                        contract: contract,
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      color: Colors.white.withOpacity(0.8),
                      visualDensity: VisualDensity.compact,
                      splashRadius: 18,
                    ),
                  ],
                  IconButton(
                    tooltip: 'Удалить контракт',
                    onPressed: () => _onRemoveContract(
                      context,
                      safe: safe,
                      contractIndex: contractIndex,
                      contractTitle: contract.title,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: Colors.white.withOpacity(0.8),
                    visualDensity: VisualDensity.compact,
                    splashRadius: 18,
                  ),
                ],
              ),
              if (isAthlete && contract.approvedOnMarket) ...[
                const SizedBox(height: 6),
                if (safe.hasPendingRewardClaim(contract))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: Text(
                      'Регулятор проверяет...',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withOpacity(0.75),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: () => _onRequestRewardClaim(
                      context,
                      contractIndex: contractIndex,
                      safe: safe,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Получить награду'),
                  ),
              ],
              if (isRegulator && contract.approvedOnMarket) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: green.withOpacity(0.45)),
                  ),
                  child: Text(
                    'Одобрено',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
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
    final uploadedSet = <String>{
      ...data.scheduleSlotPhotoUploadedKeys,
      ...data.scheduleSlotProofPhotoPaths.keys,
    };
    final pendingRows = _buildPendingAuditRows(data, uploadedSet);
    final pendingClaims = data.rewardClaimRequests
        .where((r) => r.isPending)
        .toList();
    final decidedHistory = data.auditHistory;
    final summaryHistory = data.dailySummaryHistory;
    final isRegulator = profile.isRegulator;

    return DefaultTabController(
      length: 3,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Проверка вкладов',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isRegulator
                  ? 'Смотри фото и жми ✅ или ❌.'
                  : 'Смотри, что решил родитель по твоим вкладам.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.64),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.09)),
              ),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: const Color(0xFF0A0F1E),
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withOpacity(0.5),
                dividerColor: Colors.transparent,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(
                    text:
                        'Текущие ${pendingRows.length + pendingClaims.length}',
                  ),
                  Tab(text: 'История ${decidedHistory.length}'),
                  Tab(text: 'Отчёты ${summaryHistory.length}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                children: [
                  _buildCurrentAuditList(
                    context: context,
                    theme: theme,
                    green: green,
                    pendingRows: pendingRows,
                    pendingClaims: pendingClaims,
                    isRegulator: isRegulator,
                    safe: safe,
                  ),
                  _buildAuditHistoryList(
                    theme: theme,
                    rows: decidedHistory,
                    isRegulator: isRegulator,
                  ),
                  _buildDailySummaryHistoryList(
                    theme: theme,
                    rows: summaryHistory,
                    isRegulator: isRegulator,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentAuditList({
    required BuildContext context,
    required ThemeData theme,
    required Color green,
    required List<({SafeScheduleEvent event, int dayIndex})> pendingRows,
    required List<RewardClaimRequest> pendingClaims,
    required bool isRegulator,
    required SafeProvider safe,
  }) {
    if (pendingRows.isEmpty && pendingClaims.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fact_check_outlined,
              size: 40,
              color: Colors.white.withOpacity(0.35),
            ),
            const SizedBox(height: 14),
            Text(
              'Пока нечего проверять',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isRegulator
                  ? 'Когда чемпион пришлёт фото или заявку на награду - они появятся тут.'
                  : 'Попроси родителя настроить план - тогда сможешь делать вклады и получать Монеты Нила.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.6),
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }
    final itemCount = pendingClaims.length + pendingRows.length;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i < pendingClaims.length) {
          return _buildRewardClaimCard(
            context: context,
            theme: theme,
            green: green,
            request: pendingClaims[i],
            isRegulator: isRegulator,
            safe: safe,
          );
        }
        final row = pendingRows[i - pendingClaims.length];
        return _buildAuditCard(
          context: context,
          theme: theme,
          green: green,
          row: row,
          isRegulator: isRegulator,
          safe: safe,
        );
      },
    );
  }

  Widget _buildAuditHistoryList({
    required ThemeData theme,
    required List<AuditHistoryEntry> rows,
    required bool isRegulator,
  }) {
    if (rows.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 40,
              color: Colors.white.withOpacity(0.35),
            ),
            const SizedBox(height: 14),
            Text(
              'История пока пустая',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isRegulator
                  ? 'Тут будут все проверенные вклады чемпиона - подтверждённые и отклонённые.'
                  : 'Попроси родителя настроить план - тогда сможешь делать вклады и получать Монеты Нила.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.6),
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) =>
          _buildAuditHistoryCard(theme: theme, entry: rows[i]),
    );
  }

  Widget _marketContractThumbnail(SmartContractGoal contract) {
    final path = contract.imagePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                _marketContractEmojiFallback(contract.sportEmoji),
          ),
        );
      }
    }
    return _marketContractEmojiFallback(contract.sportEmoji);
  }

  Widget _marketContractEmojiFallback(String? sportEmoji) {
    final emoji = (sportEmoji != null && sportEmoji.isNotEmpty)
        ? sportEmoji
        : '🤝';
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(emoji, style: LeesneelTheme.cardEmoji),
    );
  }

  Widget _buildContractRequestCard({
    required BuildContext context,
    required ThemeData theme,
    required Color green,
    required ContractRequestItem request,
    required bool isRegulator,
    required SafeProvider safe,
  }) {
    final createdLabel = _requestDateLabel(request.requestedAtIso);
    final isRejected = request.isRejected;
    const rejectRed = Color(0xFFE53935);
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  request.sportEmoji ?? '🤝',
                  style: LeesneelTheme.cardEmoji,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.rewardName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isRejected
                          ? 'Родитель отказал'
                          : 'Запрошено: $createdLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isRejected
                            ? rejectRed.withOpacity(0.9)
                            : Colors.white.withOpacity(0.65),
                      ),
                    ),
                  ],
                ),
              ),
              if (isRegulator)
                FilledButton(
                  onPressed: () => _onConfirmAthleteContractRequest(
                    context,
                    safe: safe,
                    requestedAtIso: request.requestedAtIso,
                    request: request,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.black,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Проверить'),
                )
              else if (!isRejected)
                FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: green.withOpacity(0.35),
                    disabledForegroundColor: Colors.black.withOpacity(0.7),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Ожидает'),
                ),
            ],
          ),
          if (!isRegulator && isRejected) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _onResubmitContractRequest(
                      context,
                      safe: safe,
                      requestedAtIso: request.requestedAtIso,
                      rewardName: request.rewardName,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Text('Запросить снова'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _onRemoveContractRequest(
                      context,
                      safe: safe,
                      requestedAtIso: request.requestedAtIso,
                      rewardName: request.rewardName,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: rejectRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Text('Удалить'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _onConfirmAthleteContractRequest(
    BuildContext context, {
    required SafeProvider safe,
    required String requestedAtIso,
    required ContractRequestItem request,
  }) async {
    final outcome = await _promptTargetCoinsForContract(
      context,
      rewardName: request.rewardName,
    );
    if (!context.mounted || outcome == null) return;
    if (outcome == _ContractCostDialogResult.reject) {
      final ok = await safe.rejectContractRequest(
        requestedAtIso: requestedAtIso,
      );
      if (!context.mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Запрос на контракт «${request.rewardName}» отклонён.',
            ),
          ),
        );
      }
      return;
    }
    if (outcome is! int) return;
    final ok = await safe.confirmContractRequest(
      requestedAtIso: requestedAtIso,
      targetCoins: outcome,
    );
    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Контракт «${request.rewardName}» опубликован на рынке для атлета.',
          ),
        ),
      );
    }
  }

  Future<void> _onResubmitContractRequest(
    BuildContext context, {
    required SafeProvider safe,
    required String requestedAtIso,
    required String rewardName,
  }) async {
    final ok = await safe.resubmitContractRequest(
      requestedAtIso: requestedAtIso,
    );
    if (!context.mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Запрос на контракт «$rewardName» снова отправлен Регулятору.',
        ),
      ),
    );
  }

  Future<void> _onRemoveContractRequest(
    BuildContext context, {
    required SafeProvider safe,
    required String requestedAtIso,
    required String rewardName,
  }) async {
    final ok = await safe.removeContractRequest(
      requestedAtIso: requestedAtIso,
    );
    if (!context.mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Запрос на контракт «$rewardName» удалён.')),
    );
  }

  Future<Object?> _promptTargetCoinsForContract(
    BuildContext context, {
    required String rewardName,
  }) {
    return showDialog<Object>(
      context: context,
      builder: (dialogContext) =>
          _ContractCostDialog(rewardName: rewardName),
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
    final slotKey = e.scheduleSlotKey(row.dayIndex);
    String? rawProof = safe.data.scheduleSlotProofPhotoPaths[slotKey];
    if (rawProof == null || rawProof.isEmpty) {
      for (final entry in safe.data.scheduleSlotProofPhotoPaths.entries) {
        if (entry.key == slotKey || entry.key.startsWith('$slotKey\x1f')) {
          rawProof = entry.value;
          break;
        }
      }
    }
    final String? resolvedProof =
        (rawProof != null && rawProof.isNotEmpty && File(rawProof).existsSync())
        ? rawProof
        : null;
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A2F18),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFFFBBF24).withOpacity(0.5),
                    ),
                  ),
                  child: Text(
                    'Ожидание',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFBBF24),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (resolvedProof != null) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: 'Фото подтверждения',
              child: _auditActionIcon(
                icon: Icons.photo_outlined,
                background: Colors.white.withOpacity(0.08),
                iconColor: Colors.white.withOpacity(0.92),
                borderColor: Colors.white.withOpacity(0.22),
                onTap: () =>
                    _showScheduleAuditProofPhoto(context, resolvedProof),
              ),
            ),
          ],
          if (isRegulator) ...[
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _auditActionIcon(
                  icon: Icons.check_rounded,
                  background: green.withOpacity(0.2),
                  iconColor: green,
                  borderColor: green.withOpacity(0.45),
                  onTap: () =>
                      _onApproveContribution(context, safe: safe, row: row),
                ),
                const SizedBox(width: 8),
                _auditActionIcon(
                  icon: Icons.close_rounded,
                  background: const Color(0xFF7F1D1D).withOpacity(0.38),
                  iconColor: const Color(0xFFF87171),
                  borderColor: const Color(0xFFF87171).withOpacity(0.45),
                  onTap: () =>
                      _onRejectContribution(context, safe: safe, row: row),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRewardClaimCard({
    required BuildContext context,
    required ThemeData theme,
    required Color green,
    required RewardClaimRequest request,
    required bool isRegulator,
    required SafeProvider safe,
  }) {
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.contractTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Запрошено: ${_requestDateLabel(request.requestedAtIso)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A2F18),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFFFBBF24).withOpacity(0.5),
                    ),
                  ),
                  child: Text(
                    'Заявка на награду',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFBBF24),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isRegulator) ...[
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _auditActionIcon(
                  icon: Icons.check_rounded,
                  background: green.withOpacity(0.2),
                  iconColor: green,
                  borderColor: green.withOpacity(0.45),
                  onTap: () => _onConfirmRewardClaim(
                    context,
                    safe: safe,
                    request: request,
                  ),
                ),
                const SizedBox(width: 8),
                _auditActionIcon(
                  icon: Icons.close_rounded,
                  background: const Color(0xFF7F1D1D).withOpacity(0.38),
                  iconColor: const Color(0xFFF87171),
                  borderColor: const Color(0xFFF87171).withOpacity(0.45),
                  onTap: () => _onRejectRewardClaim(
                    context,
                    safe: safe,
                    request: request,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showScheduleAuditProofPhoto(BuildContext context, String path) {
    final file = File(path);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Файл фото не найден на устройстве.')),
      );
      return;
    }
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Dialog(
          backgroundColor: const Color(0xFF0D1016),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Подтверждение вклада',
                        style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
                  maxWidth: MediaQuery.sizeOf(ctx).width - 32,
                ),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4,
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Не удалось открыть изображение.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAuditHistoryCard({
    required ThemeData theme,
    required AuditHistoryEntry entry,
  }) {
    final isApproved = entry.decision == AuditDecision.approved;
    final color = isApproved
        ? const Color(0xFF22C55E)
        : const Color(0xFFEF4444);
    final pillBackground = isApproved
        ? const Color(0xFF0F2B1A)
        : const Color(0xFF2B1414);
    final decidedLabel = isApproved ? 'Подтверждено' : 'Отклонено';
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.subcategoryTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_dayLabel(entry.dayIndex)} · ${_timeLabel(entry.hour, entry.minute)} · ${entry.rewardMH} МН',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$decidedLabel: ${_requestDateLabel(entry.decidedAtIso)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                if (entry.submittedAtIso != null &&
                    entry.submittedAtIso!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Отправлено: ${_requestDateLabel(entry.submittedAtIso!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: pillBackground,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color.withOpacity(0.45)),
            ),
            child: Text(
              isApproved ? 'Выполнено' : 'Отклонено',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySummaryHistoryList({
    required ThemeData theme,
    required List<DailySummaryPushEntry> rows,
    required bool isRegulator,
  }) {
    if (rows.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insights_rounded,
              size: 40,
              color: Colors.white.withOpacity(0.35),
            ),
            const SizedBox(height: 14),
            Text(
              'Отчётов пока нет',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Каждое утро в 09:00 здесь сохраняется отчёт о выполнении '
              'вкладов за вчера — основа для графиков продуктивности.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.6),
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) =>
          _buildDailySummaryHistoryCard(theme: theme, entry: rows[i]),
    );
  }

  Color _completionColor(int percent) {
    if (percent >= 100) return const Color(0xFF22C55E);
    if (percent >= 51) return const Color(0xFF84CC16);
    if (percent >= 1) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  Widget _buildDailySummaryHistoryCard({
    required ThemeData theme,
    required DailySummaryPushEntry entry,
  }) {
    final percent = entry.completionPercent;
    final color = _completionColor(percent);
    final summaryDate = entry.summaryForDateIso;
    final sentLabel = _requestDateLabel(entry.sentAtIso);
    final hasCounts = entry.plannedCount > 0;
    return GlassCard(
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Отчёт за вчера',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasCounts
                      ? 'День: $summaryDate · ${entry.completedCount} из ${entry.plannedCount} вкладов'
                      : 'День: $summaryDate · $percent% плановых вкладов',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Пуш отправлен: $sentLabel',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                if (entry.notificationBody.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    entry.notificationBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.5),
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.25),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color.withOpacity(0.45)),
            ),
            child: Text(
              '$percent%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _auditActionIcon({
    required IconData icon,
    required Color background,
    required Color iconColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background,
          border: Border.all(color: borderColor),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
    );
  }

  List<({SafeScheduleEvent event, int dayIndex})> _buildPendingAuditRows(
    SafeDashboardData data,
    Set<String> uploadedSet,
  ) {
    final rows = <({SafeScheduleEvent event, int dayIndex})>[];
    for (final key in uploadedSet) {
      final row = _rowFromScheduleSlotKey(key);
      if (row != null) rows.add(row);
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

  ({SafeScheduleEvent event, int dayIndex})? _rowFromScheduleSlotKey(
    String slotKey,
  ) {
    final parts = slotKey.split('\x1f');
    if (parts.length < 6) return null;
    final hour = int.tryParse(parts[2]);
    final minute = int.tryParse(parts[3]);
    final reward = int.tryParse(parts[4]);
    final dayIndex = int.tryParse(parts[5]);
    if (hour == null || minute == null || reward == null || dayIndex == null) {
      return null;
    }
    if (dayIndex < 0 || dayIndex > 6) return null;
    final event = SafeScheduleEvent(
      dayIndices: [dayIndex],
      categoryId: parts[0],
      subcategoryTitle: parts[1],
      hour: hour,
      minute: minute,
      rewardMH: reward,
    );
    return (event: event, dayIndex: dayIndex);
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

  Future<void> _onRejectContribution(
    BuildContext context, {
    required SafeProvider safe,
    required ({SafeScheduleEvent event, int dayIndex}) row,
  }) async {
    final rejected = await safe.rejectUploadedScheduleSlot(
      row.event,
      row.dayIndex,
    );
    if (!context.mounted || !rejected) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Вклад отклонен и возвращен атлету на повторную отправку.',
        ),
      ),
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
          imagePath: draft.imagePath,
          sportEmoji: draft.sportEmoji,
          approvedOnMarket: true,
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
    await safe.addContractRequest(
      rewardName: draft.rewardName,
      imagePath: draft.imagePath,
      sportEmoji: draft.sportEmoji,
    );
    if (!context.mounted) return;
    showContributionSuccessCelebration(
      context,
      companionAssetPath: _companionAssetPath(profile.companionId),
      heroEmoji: '🤝',
      message:
          'Запрос на контракт отправлен Регулятору. Отличный шаг к новой цели — ждём подтверждения!',
    );
  }

  Future<void> _onRequestRewardClaim(
    BuildContext context, {
    required int contractIndex,
    required SafeProvider safe,
  }) async {
    final ok = await safe.requestRewardClaim(contractIndex);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Недостаточно Монет Нила, Чемп! Надо бороться!'),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Запрос на получение награды отправлен родителю, жди подтверждения!',
        ),
      ),
    );
  }

  Future<void> _onConfirmRewardClaim(
    BuildContext context, {
    required SafeProvider safe,
    required RewardClaimRequest request,
  }) async {
    final result = await safe.confirmRewardClaim(
      contractKey: request.contractKey,
    );
    if (!context.mounted) return;
    switch (result.outcome) {
      case RewardClaimConfirmOutcome.approved:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Награда «${request.contractTitle}» выдана. Потрачено ${result.spent} МН.',
            ),
          ),
        );
        break;
      case RewardClaimConfirmOutcome.insufficientFunds:
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: const Color(0xFF0D1016),
            title: Text(
              'Не хватает Монет Нила',
              style: Theme.of(
                dialogContext,
              ).textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
            content: Text(
              'У атлета уже не хватает баланса на «${request.contractTitle}» - '
              'он потратил Монеты Нила на что-то ещё с момента запроса. '
              'Подтверждение заблокировано, заявка осталась в очереди - '
              'попробуй снова, когда баланс восстановится.',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.8),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Понятно'),
              ),
            ],
          ),
        );
        break;
      case RewardClaimConfirmOutcome.notFound:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Награда уже недоступна - заявка устарела.'),
          ),
        );
        break;
    }
  }

  Future<void> _onRejectRewardClaim(
    BuildContext context, {
    required SafeProvider safe,
    required RewardClaimRequest request,
  }) async {
    final ok = await safe.rejectRewardClaim(contractKey: request.contractKey);
    if (!context.mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Заявка на «${request.contractTitle}» отклонена, награда осталась на рынке.',
        ),
      ),
    );
  }

  Future<void> _onEditContract(
    BuildContext context, {
    required SafeProvider safe,
    required int contractIndex,
    required SmartContractGoal contract,
  }) async {
    final draft = await showNewContractSheet(context, editing: contract);
    if (draft is! ContractDraft || !context.mounted) return;
    final updated = await safe.updateSmartContractAt(
      contractIndex,
      title: draft.rewardName,
      targetCoins: draft.costCoins,
      imagePath: draft.imagePath,
      sportEmoji: draft.sportEmoji,
    );
    if (!context.mounted || !updated) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Награда обновлена.')),
    );
  }

  Future<void> _onRemoveContract(
    BuildContext context, {
    required SafeProvider safe,
    required int contractIndex,
    required String contractTitle,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: const Color(0xFF0D1016),
          title: Text(
            'Удалить награду?',
            style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          content: Text(
            'Награда «$contractTitle» исчезнет с рынка. Обратно не вернуть.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.8),
            ),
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
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    final removed = await safe.removeMarketContractAt(contractIndex);
    if (!context.mounted || !removed) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Контракт удален с рынка.')),
    );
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

  static String _requestDateLabel(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return 'недавно';
    final d = parsed.day.toString().padLeft(2, '0');
    final m = parsed.month.toString().padLeft(2, '0');
    final h = parsed.hour.toString().padLeft(2, '0');
    final min = parsed.minute.toString().padLeft(2, '0');
    return '$d.$m $h:$min';
  }

  Future<void> _onSignOut(BuildContext context) async {
    final profile = context.read<UserProvider>().profile;
    final familyId = profile?.familyId;

    final clearSafe = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: const Color(0xFF0D1016),
          title: Text(
            'Выйти из аккаунта',
            style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          content: Text(
            familyId != null && familyId.isNotEmpty
                ? 'Твои данные (счёт, план) останутся на телефоне. '
                    'Можно их стереть при выходе.'
                : 'Точно выйти? Сможешь зайти снова в любой момент.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Выйти'),
            ),
            if (familyId != null && familyId.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Выйти и очистить сейф'),
              ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Отмена'),
            ),
          ],
        );
      },
    );
    if (clearSafe == null || !context.mounted) return;

    if (clearSafe == true && familyId != null && familyId.isNotEmpty) {
      await SafeRepository(familyId: familyId).clearAll();
    }
    await context.read<UserProvider>().signOut();
  }

  void _openNeilAcademy(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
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

/// Диалог ввода стоимости контракта регулятором.
class _ContractCostDialog extends StatefulWidget {
  const _ContractCostDialog({required this.rewardName});

  final String rewardName;

  @override
  State<_ContractCostDialog> createState() => _ContractCostDialogState();
}

class _ContractCostDialogState extends State<_ContractCostDialog> {
  late final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const rejectRed = Color(0xFFE53935);
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: const Color(0xFF0D1016),
      title: Row(
        children: [
          Expanded(
            child: Text(
              'Сколько это стоит?',
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            color: Colors.white.withOpacity(0.72),
            tooltip: 'Закрыть',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.rewardName,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.72),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Монеты Нила (МН)',
              hintText: 'Например: 500',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    _ContractCostDialogResult.reject,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: rejectRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Отказаться'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    final n = int.tryParse(_controller.text.trim());
                    if (n != null && n >= 1) {
                      Navigator.of(context).pop(n);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16FF76),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('На рынок'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
