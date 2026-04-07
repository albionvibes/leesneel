import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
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
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                        _buildPlaceholderTab(theme, 'Аудит'),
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
    Icons.savings_outlined,          // Сейф — копилка/накопления
    Icons.show_chart_outlined,      // вкладка 1: у регулятора — график; у атлета — календарь
    Icons.fact_check_outlined,      // Аудит — проверка
    Icons.store_outlined,           // Рынок — магазин/торговля
    Icons.person_outline_rounded,   // Профиль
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
                icon:
                    Icon(Icons.calendar_month_rounded, size: 20, color: green),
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
              photoUploadedSlotKeys:
                  data.scheduleSlotPhotoUploadedKeys.toSet(),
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
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: (profile.isAthlete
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
                      text: '0 МН',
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
                onTap: () => showNewContractSheet(context),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: (isAthlete
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF16FF76))
                              .withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isAthlete ? Icons.handshake_outlined : Icons.add_rounded,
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
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Center(
              child: Column(
                children: [
                  Text(
                    isAthlete
                        ? 'Добро пожаловать на Рынок!'
                        : 'Рынок наград',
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
