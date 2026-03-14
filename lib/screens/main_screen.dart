import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/user_provider.dart';
import 'new_contract_sheet.dart';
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
      body: SafeArea(
        child: Column(
          children: [
            // Верхняя панель: логотип, Академия, уведомления, роль, баланс
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        offset: const Offset(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        color: const Color(0xFF0D1016),
                        onSelected: (value) {
                          if (value == 'logout') {
                            context.read<UserProvider>().signOut();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem<String>(
                            value: 'logout',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.logout_rounded,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                                SizedBox(width: 12),
                                Text('Выйти'),
                              ],
                            ),
                          ),
                        ],
                        child: _HeaderChip(
                          icon: profile.isAthlete
                              ? Icons.bolt_rounded
                              : Icons.shield_outlined,
                          label: profile.roleTitle,
                          onTap: () {},
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Контент выбранной вкладки
            Expanded(
              child: IndexedStack(
                index: selectedIndex,
                children: [
                  _buildPlaceholderTab(theme, 'Сейф'),
                  _buildPlaceholderTab(theme, 'График'),
                  _buildPlaceholderTab(theme, 'Стол Аудита'),
                  _buildMarketTab(context, theme, green, profile),
                  _buildProfileTab(context, theme, green, profile),
                ],
              ),
            ),
            // Нижняя навигация
            _NeonNavBar(
              selectedIndex: selectedIndex,
              onTap: (index) => nav.currentIndex = index,
              items: const [
                _NavBarItemData(icon: Icons.grid_view_rounded, label: 'Сейф'),
                _NavBarItemData(icon: Icons.calendar_today_rounded, label: 'График'),
                _NavBarItemData(icon: Icons.menu_book_rounded, label: 'Стол Аудита'),
                _NavBarItemData(icon: Icons.description_outlined, label: 'Рынок'),
                _NavBarItemData(icon: Icons.person_outline_rounded, label: 'Профиль'),
              ],
            ),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
          Material(
            color: const Color(0xFF0D1016),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => showNewContractSheet(context),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.08),
                  ),
                ),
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
          const SizedBox(height: 32),
          Center(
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text.rich(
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
                ),
              ],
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

class _NavBarItemData {
  const _NavBarItemData({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

class _NeonNavBar extends StatelessWidget {
  const _NeonNavBar({
    required this.selectedIndex,
    required this.onTap,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;
  final List<_NavBarItemData> items;

  static const _duration = Duration(milliseconds: 220);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1016),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isSelected = selectedIndex == index;
          return _NeonNavItem(
            icon: item.icon,
            label: item.label,
            isSelected: isSelected,
            neonColor: green,
            duration: _duration,
            curve: _curve,
            onTap: () => onTap(index),
          );
        }),
      ),
    );
  }
}

class _NeonNavItem extends StatefulWidget {
  const _NeonNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.neonColor,
    required this.duration,
    required this.curve,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final Color neonColor;
  final Duration duration;
  final Curve curve;
  final VoidCallback onTap;

  @override
  State<_NeonNavItem> createState() => _NeonNavItemState();
}

class _NeonNavItemState extends State<_NeonNavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1, end: 0.88).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final green = widget.neonColor;

    return GestureDetector(
      onTapDown: (_) => _scaleController.forward(),
      onTapUp: (_) => _scaleController.reverse(),
      onTapCancel: () => _scaleController.reverse(),
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: childContent(green),
      ),
    );
  }

  Widget childContent(Color green) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: widget.duration,
            switchInCurve: widget.curve,
            switchOutCurve: widget.curve,
            child: Icon(
              widget.icon,
              key: ValueKey(widget.isSelected),
              size: 24,
              color: widget.isSelected
                  ? green
                  : Colors.white.withOpacity(0.45),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: widget.duration,
            curve: widget.curve,
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  color: widget.isSelected
                      ? green
                      : Colors.white.withOpacity(0.45),
                  fontWeight:
                      widget.isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
            child: Text(widget.label),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: widget.duration,
            curve: widget.curve,
            width: widget.isSelected ? 24 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }
}
