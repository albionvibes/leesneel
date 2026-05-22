import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/family_models.dart';
import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../services/invite_code_service.dart';
import '../services/onboarding_link_service.dart';
import '../widgets/dots_indicator.dart';
import '../widgets/leesneel_content_inset.dart';
import 'sport_selection_page.dart';

/// 4/6 — Ключ семьи: показ (создатель) или ввод с проверкой (вторая роль).
class ParentKeyPage extends StatefulWidget {
  const ParentKeyPage({
    super.key,
    required this.data,
    this.generatedInviteCode,
  });

  final OnboardingData data;
  final String? generatedInviteCode;

  @override
  State<ParentKeyPage> createState() => _ParentKeyPageState();
}

class _ParentKeyPageState extends State<ParentKeyPage> {
  late final TextEditingController _controller;
  final _linkService = OnboardingLinkService();
  bool _busy = false;
  String? _errorMessage;

  bool get _isGenerated => widget.generatedInviteCode != null;
  bool get _isRegulator => widget.data.role == AppRole.regulator;

  String get _generatedKeyTitle =>
      _isRegulator ? 'Ключ для ребёнка' : 'Ключ для родителя';

  String get _generatedKeyHint => _isRegulator
      ? 'Передай этот ключ Атлету (Чемпиону) для связки аккаунтов.'
      : 'Передай этот ключ Регулятору (родителю) для связки аккаунтов.';

  String get _enterKeyTitle => _isRegulator
      ? 'Введи ключ от Чемпиона'
      : 'Введи ключ от Регулятора';

  String get _enterKeyHint => _isRegulator
      ? 'Вставь ключ, который тебе дал Атлет (ребёнок)'
      : 'Вставь ключ, который тебе дал Регулятор (родитель)';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.generatedInviteCode ?? '',
    );
    if (!_isGenerated) {
      _controller.addListener(() {
        if (_errorMessage != null) setState(() => _errorMessage = null);
        setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onRedeemLink() async {
    final key = InviteCodeService.normalize(_controller.text);
    if (key.isEmpty || _busy) return;

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    final result = await _linkService.redeemCode(widget.data, key);
    if (!mounted) return;

    setState(() => _busy = false);

    if (result.failure != null) {
      setState(() {
        _errorMessage = redeemFailureMessage(
          result.failure!,
          expectedTarget: _linkService.expectedTargetForRole(widget.data.role),
        );
      });
      return;
    }

    final linked = result.data!;
    if (linked.familyId == null || linked.familyId!.isEmpty) {
      setState(() => _errorMessage = 'Не удалось привязать семью.');
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SportSelectionPage(data: linked),
      ),
    );
  }

  void _onCreatorContinue() {
    if (widget.data.familyId == null || widget.data.familyId!.isEmpty) {
      setState(() => _errorMessage = 'Семья не создана. Вернитесь назад.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SportSelectionPage(data: widget.data),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final canProceed = _isGenerated
        ? widget.data.familyId != null && widget.data.familyId!.isNotEmpty
        : _controller.text.trim().isNotEmpty && !_busy;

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
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: 16),
            const DotsIndicator(activeIndex: 3, count: 6),
            const SizedBox(height: 40),
            Icon(Icons.key_rounded, size: 56, color: green),
            const SizedBox(height: 20),
            Text(
              _isGenerated ? _generatedKeyTitle : _enterKeyTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              _isGenerated ? _generatedKeyHint : _enterKeyHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.64),
              ),
              textAlign: TextAlign.center,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFFEF4444),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 28),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    readOnly: _isGenerated || _busy,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'monospace',
                      letterSpacing: 1.2,
                    ),
                    decoration: InputDecoration(
                      hintText: _isGenerated ? null : 'ABCD-EFGH-JKLM',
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
                ),
                if (_isGenerated) ...[
                  const SizedBox(width: 12),
                  Material(
                    color: Colors.transparent,
                    child: IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF0D1016),
                        foregroundColor: green,
                        padding: const EdgeInsets.all(12),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 22),
                      onPressed: () {
                        final text = _controller.text;
                        if (text.isEmpty) return;
                        Clipboard.setData(ClipboardData(text: text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ключ скопирован'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Color(0xFF0D1016),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      canProceed ? green : Colors.white.withOpacity(0.08),
                  elevation: canProceed ? 4 : 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: canProceed
                    ? () {
                        if (_isGenerated) {
                          _onCreatorContinue();
                        } else {
                          _onRedeemLink();
                        }
                      }
                    : null,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : Text(
                        _isGenerated ? 'Продолжить' : 'Связать аккаунт',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: canProceed ? Colors.black : Colors.white70,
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
