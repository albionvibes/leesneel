import 'package:flutter/material.dart';

import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';

/// Онбординг-раздел «Стрик и рейтинг PRO» для регулятора.
class RegulatorNeilAcademyProPage extends StatefulWidget {
  const RegulatorNeilAcademyProPage({super.key, required this.companionId});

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
  State<RegulatorNeilAcademyProPage> createState() =>
      _RegulatorNeilAcademyProPageState();
}

class _RegulatorNeilAcademyProPageState
    extends State<RegulatorNeilAcademyProPage> {
  static const List<String> _slides = [
    'Каждый день, когда Атлет делает хотя бы один вклад, его PRO-рейтинг растет на +2%.',
    'Пропуск дня — это -1% к рейтингу. Дисциплина стоит дорого, но награда еще дороже!',
    'Стрик 🔥 — это счетчик дней подряд с вкладами у Атлета. 1 день без вкладов — огонь тлеет. 2 дня — стрик обнуляется.',
    'Рейтинг PRO 80%+ открывает Matching (скидка 25% на рынке). 90%+ дает множитель 1.25x к наградам!',
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final isFirst = _index == 0;
    final isLast = _index == _slides.length - 1;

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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: List.generate(_slides.length, (i) {
                          final active = i <= _index;
                          return Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(
                                right: i == _slides.length - 1 ? 0 : 6,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? green
                                    : Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withOpacity(0.75),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Стрик и рейтинг PRO',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Center(child: _NeilAvatar(companionId: widget.companionId)),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    key: ValueKey(_index),
                    constraints: const BoxConstraints(maxWidth: 420),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1016),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Text(
                      _slides[_index],
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${_index + 1} / ${_slides.length}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white.withOpacity(0.55),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isFirst
                            ? null
                            : () => setState(() => _index = _index - 1),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.2),
                          ),
                          backgroundColor: Colors.white.withOpacity(0.04),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Назад',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white.withOpacity(
                              isFirst ? 0.45 : 0.86,
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          if (isLast) {
                            Navigator.of(context).pop();
                            return;
                          }
                          setState(() => _index = _index + 1);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isLast ? 'Готово' : 'Далее',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.black,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NeilAvatar extends StatelessWidget {
  const _NeilAvatar({required this.companionId});

  final String companionId;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: green.withOpacity(0.25), width: 2),
        color: Colors.white.withOpacity(0.03),
      ),
      child: ClipOval(
        child: Image.asset(
          RegulatorNeilAcademyProPage.companionAssetPath(companionId),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.school_rounded, color: green, size: 44),
        ),
      ),
    );
  }
}
