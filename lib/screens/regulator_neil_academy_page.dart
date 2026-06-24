import 'package:flutter/material.dart';

import '../companion_copy.dart';
import '../widgets/glass_card.dart';
import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';
import 'neil_academy_attention_page.dart';
import 'regulator_neil_academy_intro_page.dart';
import 'regulator_neil_academy_pro_page.dart';

/// Первая страница «Академии Нила» для регулятора.
class RegulatorNeilAcademyPage extends StatelessWidget {
  const RegulatorNeilAcademyPage({
    super.key,
    required this.displayName,
    required this.companionId,
  });

  final String displayName;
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final regulatorName = displayName.trim().isNotEmpty
        ? displayName.trim()
        : 'Регулятор';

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
                const SizedBox(height: 16),
                Row(
                  children: [
                    IconButton(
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
                    const SizedBox(width: 10),
                    Icon(
                      Icons.school_rounded,
                      size: 20,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      CompanionCopy.academyTitle(companionId),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GlassCard(
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          companionAssetPath(companionId),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => CircleAvatar(
                            radius: 28,
                            backgroundColor: green.withOpacity(0.2),
                            child: Icon(
                              Icons.school_rounded,
                              color: green,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Привет, $regulatorName! Здесь собраны быстрые подсказки для роли Регулятора. Я — ${CompanionCopy.firstName(companionId)}, и помогу тебе выстроить систему прогресса Атлета.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _AcademyMenuCard(
                  icon: Icons.menu_book_rounded,
                  iconColor: green,
                  title: 'Суть Leesneel за 60 секунд',
                  subtitle: '4 слайда',
                  onTap: () => _openEssenceSlides(context),
                ),
                const SizedBox(height: 12),
                _AcademyMenuCard(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFF34D399),
                  title: 'Стрик и рейтинг PRO',
                  subtitle: '4 слайда',
                  onTap: () => _openProSlides(context),
                ),
                const SizedBox(height: 20),
                _AcademySectionLabel(label: 'Практики'),
                const SizedBox(height: 10),
                _AcademyMenuCard(
                  icon: Icons.psychology_outlined,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Монеты Внимания',
                  subtitle: 'Крутость · Мечты · Фигня · 5 слайдов',
                  onTap: () => _openAttentionSlides(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openEssenceSlides(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RegulatorNeilAcademyIntroPage(companionId: companionId),
      ),
    );
  }

  void _openProSlides(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RegulatorNeilAcademyProPage(companionId: companionId),
      ),
    );
  }

  void _openAttentionSlides(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NeilAcademyAttentionPage(companionId: companionId),
      ),
    );
  }
}

class _AcademySectionLabel extends StatelessWidget {
  const _AcademySectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 14, color: const Color(0xFFF59E0B)),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Colors.white.withOpacity(0.6),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _AcademyMenuCard extends StatelessWidget {
  const _AcademyMenuCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      borderRadius: BorderRadius.circular(18),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: Colors.white.withOpacity(0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
