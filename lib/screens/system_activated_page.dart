import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/dots_indicator.dart';
import 'main_screen.dart';

/// 6/6 — Система активирована: приветствие и переход в приложение.
class SystemActivatedPage extends StatelessWidget {
  const SystemActivatedPage({
    super.key,
    required this.data,
  });

  final OnboardingData data;

  String get _companionId => data.companionId ?? 'neil';
  String get _userName => data.displayName ?? '';
  /// Отображаемое имя компаньона (Нил или Нилли) для подписи и текста.
  String get _companionDisplayName =>
      _companionId == 'nilli' ? 'Нилли' : 'Нил';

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
    final green = theme.colorScheme.primary;
    final companionAsset = _companionAssetPath(_companionId);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              const DotsIndicator(activeIndex: 5, count: 6),
              const SizedBox(height: 48),
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.06),
                  boxShadow: [
                    BoxShadow(
                      color: green.withOpacity(0.2),
                      blurRadius: 32,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  companionAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.person_rounded,
                    color: Colors.white.withOpacity(0.4),
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Система активирована',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1016),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.08),
                  ),
                ),
                child: data.role == AppRole.regulator
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Система контроля готова. Установите график вклада активов чемпиона (тренировки, сон, питание, спортивное обучение), чтобы $_companionDisplayName начал аудит дисциплины.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '— $_companionDisplayName',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_userName, Сейф активирован. Чтобы начать получать Nil Coins (NC), нам нужна цель. Заключим твой первый смарт-контракт?',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '— $_companionDisplayName',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    elevation: 4,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    await context
                        .read<UserProvider>()
                        .completeOnboarding(data.toProfile());
                    if (!context.mounted) return;
                    final openScheduleTab = data.role == AppRole.regulator;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => MultiProvider(
                          providers: [
                            ChangeNotifierProvider<BottomNavProvider>(
                              create: (_) => BottomNavProvider(
                                initialIndex: openScheduleTab ? 1 : null,
                              ),
                            ),
                            ChangeNotifierProvider<SafeProvider>(
                              create: (_) => SafeProvider()..load(),
                            ),
                          ],
                          child: const MainScreen(),
                        ),
                      ),
                      (_) => false,
                    );
                  },
                  child: data.role == AppRole.regulator
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '📅',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Настроить расписание',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '🎯',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Установить цель',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
