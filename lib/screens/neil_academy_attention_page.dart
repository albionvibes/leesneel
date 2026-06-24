import 'package:flutter/material.dart';

import '../widgets/leesneel_background.dart';
import '../widgets/leesneel_content_inset.dart';

String _companionAssetPath(String id) =>
    id == 'nilli' ? 'assets/img/companion_nilli.jpg' : 'assets/img/companion_neil.jpg';

/// Раздел «Монеты Внимания» — объясняет Крутость / Мечты / Фигня.
/// Используется как атлетом, так и регулятором.
class NeilAcademyAttentionPage extends StatefulWidget {
  const NeilAcademyAttentionPage({super.key, required this.companionId});

  final String companionId;

  @override
  State<NeilAcademyAttentionPage> createState() =>
      _NeilAcademyAttentionPageState();
}

class _NeilAcademyAttentionPageState extends State<NeilAcademyAttentionPage> {
  static const List<_Slide> _slides = [
    _Slide(
      emoji: '🪙',
      text:
          'У каждого из нас только 10 монет Внимания в сутки. Это главная валюта жизни — не деньги, не время, а именно Внимание. Куда уходит — туда растёшь.',
    ),
    _Slide(
      emoji: '🎯',
      text:
          'Твоё внимание уходит в 3 места. У каждого — своё название. '
          'Именно от этого зависит кем ты станешь.',
    ),
    _Slide(
      emoji: '🏆',
      text:
          'Магазин Крутости: тренировка, разбор игры, разговор с тренером. '
          'Монеты, потраченные здесь — превращаются в навык и результат на поле.',
    ),
    _Slide(
      emoji: '🌟',
      text:
          'Магазин Мечтаний: учёба, чтение, планирование. '
          'Медленная инвестиция в себя — эффект приходит через месяцы, но именно она отделяет победителей.',
    ),
    _Slide(
      emoji: '🗑',
      text:
          'Магазин Фигни: соцсети, стримы, безделье. '
          'Монеты сгорают без следа. Великие Чемпы туда заходят редко. '
          'Теперь ты сам видишь сколько.',
    ),
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final isFirst = _index == 0;
    final isLast = _index == _slides.length - 1;
    final slide = _slides[_index];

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
                  'Монеты Внимания',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Center(
                  child: _NeilAvatar(companionId: widget.companionId),
                ),
                const SizedBox(height: 16),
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
                      border: Border.all(
                        color: Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          slide.emoji,
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.text,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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

class _Slide {
  const _Slide({required this.emoji, required this.text});
  final String emoji;
  final String text;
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
          _companionAssetPath(companionId),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.psychology_outlined, color: green, size: 44),
        ),
      ),
    );
  }
}
