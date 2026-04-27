import 'package:flutter/material.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../widgets/leesneel_content_inset.dart';
import '../widgets/dots_indicator.dart';
import 'system_activated_page.dart';

/// 5/6 — Выбор основной спортивной дисциплины.
class SportSelectionPage extends StatefulWidget {
  const SportSelectionPage({super.key, required this.data});

  final OnboardingData data;

  @override
  State<SportSelectionPage> createState() => _SportSelectionPageState();
}

class _SportSelectionPageState extends State<SportSelectionPage> {
  static const String _otherSportId = 'other';

  String? _selectedSportId;
  late final TextEditingController _customSportController;

  static const List<({String id, String label, String emoji})> _sports = [
    (id: 'football', label: 'Футбол', emoji: '⚽'),
    (id: 'boxing', label: 'Бокс', emoji: '🥊'),
    (id: 'tennis', label: 'Теннис', emoji: '🎾'),
    (id: 'hockey', label: 'Хоккей', emoji: '🏒'),
    (id: 'swimming', label: 'Плавание', emoji: '🏊'),
    (id: _otherSportId, label: 'Другое', emoji: '🏆'),
  ];

  bool get _isOtherSportSelected => _selectedSportId == _otherSportId;

  bool get _canContinue {
    if (_selectedSportId == null) return false;
    if (!_isOtherSportSelected) return true;
    return _customSportController.text.trim().isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _customSportController = TextEditingController();
    _customSportController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _customSportController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final sportTitle = widget.data.role == AppRole.regulator
        ? 'Основной вид спорта твоего Чемпиона'
        : 'Твой основной вид спорта';

    return Scaffold(
      body: LeesneelContentInset(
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
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: 16),
            const DotsIndicator(activeIndex: 4, count: 6),
            const SizedBox(height: 48),
            Text(
              'Выбери дисциплину',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              sportTitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.64),
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.85,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                children: _sports.map((s) {
                  return _SportCard(
                    id: s.id,
                    label: s.label,
                    emoji: s.emoji,
                    isSelected: _selectedSportId == s.id,
                    onTap: () {
                      setState(() {
                        _selectedSportId = s.id;
                      });
                    },
                  );
                }).toList(),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: _isOtherSportSelected
                  ? Padding(
                      key: const ValueKey('custom-sport-field'),
                      padding: const EdgeInsets.only(top: 8),
                      child: TextField(
                        controller: _customSportController,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          hintText: 'Вид спорта',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF0D1016),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: Colors.white.withOpacity(0.18),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: green, width: 1.4),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _canContinue
                      ? green
                      : Colors.white.withOpacity(0.08),
                  elevation: _canContinue ? 4 : 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _canContinue
                    ? () {
                        final sportId = _isOtherSportSelected
                            ? _customSportController.text.trim()
                            : _selectedSportId;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SystemActivatedPage(
                              data: widget.data.copyWith(sportId: sportId),
                            ),
                          ),
                        );
                      }
                    : null,
                child: Text(
                  'Продолжить',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _canContinue ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SportCard extends StatefulWidget {
  const _SportCard({
    required this.id,
    required this.label,
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  final String id;
  final String label;
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SportCard> createState() => _SportCardState();
}

class _SportCardState extends State<_SportCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final isActive = widget.isSelected || _isHovered || _isPressed;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1016),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive ? green : Colors.white.withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: isActive
                    ? green.withOpacity(0.35)
                    : Colors.black.withOpacity(0.5),
                blurRadius: isActive ? 22 : 18,
                spreadRadius: isActive ? 1 : 0,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(widget.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
