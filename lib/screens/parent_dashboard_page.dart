import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';
import 'athlete_sport_events_page.dart';
import 'deposit_cost_sheet.dart';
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
class SafeTabContent extends StatelessWidget {
  const SafeTabContent({
    super.key,
    required this.companionId,
    required this.isRegulator,
  });

  final String companionId;
  final bool isRegulator;

  static const _green = Color(0xFF16FF76);
  static const _surface = Color(0xFF0D1016);
  static const _badgeNeeded = Color(0xFFC4A77D);

  static String _companionAssetPath(String id) {
    switch (id) {
      case 'nilli':
        return 'assets/img/companion_nilli.jpg';
      case 'neil':
      default:
        return 'assets/img/companion_neil.jpg';
    }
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
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(theme, data),
          const SizedBox(height: 24),
          _buildPartnerBlock(theme),
          const SizedBox(height: 24),
          if (!isRegulator) ...[
            _buildChampionDepositButtons(context, theme, data),
            const SizedBox(height: 16),
          ],
          if (isRegulator) ...[
            _buildTilesGrid(context, theme, data),
            const SizedBox(height: 24),
          ],
          _buildSmartContractSection(context, theme, data),
        ],
      ),
    );
  }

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
                          color: SafeTabContent._green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'NC',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: SafeTabContent._green.withOpacity(0.8),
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

  Widget _buildPartnerBlock(ThemeData theme) {
    return _GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              _companionAssetPath(companionId),
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CircleAvatar(
                radius: 28,
                backgroundColor: SafeTabContent._green.withOpacity(0.2),
                child: Icon(
                  Icons.person_rounded,
                  color: SafeTabContent._green,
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
                  TextSpan(
                    text: '«Академия Нила»',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SafeTabContent._green,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      size: 16,
                      color: SafeTabContent._green,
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
    final showRegulatorSetupTiles = isRegulator;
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
            subtitle: 'Установите цены',
            borderColor: SafeTabContent._green,
            badge: data.hasContributionCostSetup ? null : 'Нужно',
            badgeColor: SafeTabContent._badgeNeeded,
            onTap: () => _openContributionCost(context),
          ),
        if (showRegulatorSetupTiles && data.hasContributionCostSetup)
          _DashboardTile(
            icon: Icons.calendar_month_rounded,
            title: 'Управление графиком',
            subtitle: 'Составьте план',
            borderColor: const Color(0xFF2563EB),
            badge: data.scheduleConfigured ? null : 'Нужно',
            badgeColor: SafeTabContent._badgeNeeded,
            onTap: () => _openScheduleConfig(context),
          ),
        _DashboardTile(
          icon: Icons.description_outlined,
          title: 'Конструктор контрактов',
          subtitle: data.contractsCount > 0
              ? '${data.contractsCount}'
              : '(Нет)',
          borderColor: SafeTabContent._green,
          onTap: () {},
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
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildChampionDepositButtons(
    BuildContext context,
    ThemeData theme,
    SafeDashboardData data,
  ) {
    return Row(
      children: [
        Expanded(
          child: _DepositTypeButton(
            icon: Icons.bolt_rounded,
            label: 'Вклад: Спорт',
            accentColor: const Color(0xFF16FF76),
            onTap: () => _onChampionSportTap(context, data, companionId),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _DepositTypeButton(
            icon: Icons.nightlight_round,
            label: 'Вклад: Поведение Чемпиона',
            accentColor: const Color(0xFF4F74FF),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Логика для этой кнопки будет добавлена позже.',
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _onChampionSportTap(
    BuildContext context,
    SafeDashboardData data,
    String companionId,
  ) {
    final sportCategory = data.depositCategories
        .cast<DepositCategory?>()
        .firstWhere((cat) => cat?.id == 'sport', orElse: () => null);
    final sportUnlocked =
        sportCategory != null &&
        sportCategory.subcategories.any((sub) => sub.active);
    if (!sportUnlocked) {
      _showSportLockedDialog(context);
      return;
    }
    // SafeProvider висит только над MainScreen; новый route навигатора — снаружи этого
    // поддерева, поэтому передаём тот же экземпляр через .value.
    final safe = context.read<SafeProvider>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<SafeProvider>.value(
          value: safe,
          child: AthleteSportEventsPage(companionId: companionId),
        ),
      ),
    );
  }

  void _showSportLockedDialog(BuildContext context) {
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
                  'Вклад: Спорт',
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

  Widget _buildSmartContractSection(
    BuildContext context,
    ThemeData theme,
    SafeDashboardData data,
  ) {
    const _cardAccent = Color(0xFF2563EB);
    if (data.smartContracts.isEmpty) {
      // Пустое состояние: призыв создать первый смарт-контракт
      return _GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardAccent.withOpacity(0.2), width: 1),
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
                Text(
                  'Смарт-контракты',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Твои цели появятся здесь. Создай свой первый смарт-контракт, чтобы начать копить на мечту!',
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
    // Есть контракты — показываем первый (или список)
    final contract = data.smartContracts.first;
    final progress = contract.progress;
    return _buildSmartContractCard(theme, contract, _cardAccent);
  }

  Widget _buildSmartContractCard(
    ThemeData theme,
    SmartContractGoal contract,
    Color accent,
  ) {
    final progress = contract.progress;
    return _GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: accent.withOpacity(0.2), width: 1),
      child: Stack(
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
            padding: const EdgeInsets.all(16),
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
                        Icons.sports_soccer_rounded,
                        color: Colors.white70,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Смарт-контракт',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            contract.title,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${contract.progressPercent}%',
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
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      SafeTabContent._green,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${contract.currentCoins} Монет Нила',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    Text(
                      '${contract.targetCoins} Монет Нила',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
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
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: accentColor.withOpacity(0.28), width: 1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  accentColor.withOpacity(0.14),
                  accentColor.withOpacity(0.05),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.65, 1.0],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accentColor, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
