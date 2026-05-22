import 'package:flutter/material.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../services/onboarding_link_service.dart';
import '../widgets/dots_indicator.dart';
import '../widgets/leesneel_content_inset.dart';
import 'parent_key_page.dart';

/// 3/6 — Связка аккаунтов (симметрично: обе роли могут создать ключ или ввести чужой).
class AccountLinkingPage extends StatefulWidget {
  const AccountLinkingPage({
    super.key,
    required this.data,
  });

  final OnboardingData data;

  @override
  State<AccountLinkingPage> createState() => _AccountLinkingPageState();
}

class _AccountLinkingPageState extends State<AccountLinkingPage> {
  final _linkService = OnboardingLinkService();
  bool _creatingFamily = false;

  bool get _isRegulator => widget.data.role == AppRole.regulator;

  String get _partnerLabel => _isRegulator ? 'Атлета (Чемпиона)' : 'Регулятора';

  Future<void> _onCreateFamily() async {
    if (_creatingFamily) return;
    setState(() => _creatingFamily = true);
    try {
      final linked = await _linkService.setupFamily(widget.data);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ParentKeyPage(
            data: linked,
            generatedInviteCode: linked.lastInviteCode!,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _creatingFamily = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    final question = _isRegulator
        ? 'У вас есть ключ от ребёнка?'
        : 'У тебя есть ключ от родителя?';

    return Scaffold(
      body: LeesneelContentInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            _backButton(context),
            const SizedBox(height: 16),
            const DotsIndicator(activeIndex: 2, count: 6),
            const SizedBox(height: 48),
            Icon(Icons.key_rounded, size: 64, color: green),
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
              ),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            _KeyOptionCard(
              title: 'У меня есть ключ',
              subtitle: _isRegulator
                  ? 'Введу ключ от Чемпиона'
                  : 'Введу ключ от Регулятора',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ParentKeyPage(data: widget.data),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _KeyOptionCard(
              title: 'У меня нет ключа',
              subtitle: _creatingFamily
                  ? 'Создаём…'
                  : 'Создам новый для $_partnerLabel',
              onTap: _creatingFamily ? null : _onCreateFamily,
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return Align(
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
  final VoidCallback? onTap;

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
    final enabled = widget.onTap != null;
    final bool isActive = enabled && (_isHovered || _isPressed);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _isPressed = false) : null,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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
                  color: enabled ? Colors.white : Colors.white54,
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
