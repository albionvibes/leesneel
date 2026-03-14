import 'package:flutter/material.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../widgets/dots_indicator.dart';
import 'parent_key_page.dart';

/// 3/6 — Связка аккаунтов: для атлета — ключ от родителя; для регулятора — ключ от ребёнка.
class AccountLinkingPage extends StatelessWidget {
  const AccountLinkingPage({
    super.key,
    required this.data,
  });

  final OnboardingData data;

  bool get _isRegulator => data.role == AppRole.regulator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    final question = _isRegulator
        ? 'У вас есть ключ от ребёнка?'
        : 'У тебя есть ключ от родителя?';
    final option1Title = 'У меня есть ключ';
    final option1Subtitle =
        _isRegulator ? 'Введу ключ от Чемпиона' : 'Введу ключ от Регулятора';
    final option2Title = 'У меня нет ключа';
    final option2Subtitle =
        _isRegulator ? 'Создам новый для ребёнка' : 'Создам новый для родителя';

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
              const DotsIndicator(activeIndex: 2, count: 6),
              const SizedBox(height: 48),
              Icon(
                Icons.key_rounded,
                size: 64,
                color: green,
              ),
              const SizedBox(height: 24),
              Text(
                'Связка аккаунтов',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                question,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.64),
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              _KeyOptionCard(
                title: option1Title,
                subtitle: option1Subtitle,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ParentKeyPage(data: data),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _KeyOptionCard(
                title: option2Title,
                subtitle: option2Subtitle,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ParentKeyPage(
                        data: data,
                        initialKey: generateParentKey(),
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyOptionCard extends StatefulWidget {
  const _KeyOptionCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_KeyOptionCard> createState() => _KeyOptionCardState();
}

class _KeyOptionCardState extends State<_KeyOptionCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final bool isActive = _isHovered || _isPressed;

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
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1016),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isActive ? green : Colors.white.withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: isActive
                    ? green.withOpacity(0.45)
                    : Colors.black.withOpacity(0.5),
                blurRadius: isActive ? 28 : 24,
                spreadRadius: isActive ? 1.5 : 0,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withOpacity(0.64),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
