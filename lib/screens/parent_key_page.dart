import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../widgets/dots_indicator.dart';
import 'sport_selection_page.dart';

/// 4/6 — Ввод или отображение ключа связки: для атлета — ключ от Регулятора; для регулятора — ключ от ребёнка.
/// [initialKey] — если передан, показываем сгенерированный ключ (только чтение + копировать).
class ParentKeyPage extends StatefulWidget {
  const ParentKeyPage({
    super.key,
    required this.data,
    this.initialKey,
  });

  final OnboardingData data;
  final String? initialKey;

  @override
  State<ParentKeyPage> createState() => _ParentKeyPageState();
}

class _ParentKeyPageState extends State<ParentKeyPage> {
  late final TextEditingController _controller;
  bool get _isGenerated => widget.initialKey != null;
  bool get _isRegulator => widget.data.role == AppRole.regulator;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialKey ?? '');
    if (!_isGenerated) {
      _controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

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
              const DotsIndicator(activeIndex: 3, count: 6),
              const SizedBox(height: 40),
              Icon(
                Icons.key_rounded,
                size: 56,
                color: green,
              ),
              const SizedBox(height: 20),
              Text(
                _isGenerated
                    ? (_isRegulator ? 'Ключ для ребёнка' : 'Ключ для родителя')
                    : (_isRegulator
                        ? 'Введи ключ от Чемпиона'
                        : 'Введи ключ от Регулятора'),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _isGenerated
                    ? (_isRegulator
                        ? 'Передай этот ключ ребёнку для связки аккаунтов'
                        : 'Передай этот ключ родителю для связки аккаунтов')
                    : (_isRegulator
                        ? 'Вставь ключ, который тебе дал ребёнок'
                        : 'Вставь ключ, который тебе дал Регулятор'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.64),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      readOnly: _isGenerated,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'monospace',
                        letterSpacing: 1.2,
                      ),
                      decoration: InputDecoration(
                        hintText: _isGenerated ? null : 'Вставь ключ',
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0D1016),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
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
                          borderSide: BorderSide(
                            color: green,
                            width: 1.4,
                          ),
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
                            SnackBar(
                              content: const Text('Ключ скопирован'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: const Color(0xFF0D1016),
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
                    backgroundColor: _isGenerated ||
                            _controller.text.trim().isNotEmpty
                        ? green
                        : Colors.white.withOpacity(0.08),
                    elevation:
                        _isGenerated || _controller.text.trim().isNotEmpty
                            ? 4
                            : 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isGenerated || _controller.text.trim().isNotEmpty
                      ? () {
                          final key = _controller.text.trim();
                          final nextData = widget.data.copyWith(parentKey: key);
                          if (_isGenerated) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SportSelectionPage(
                                  data: nextData,
                                ),
                              ),
                            );
                            return;
                          }
                          if (key.isEmpty) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SportSelectionPage(
                                data: nextData,
                              ),
                            ),
                          );
                        }
                      : null,
                  child: Text(
                    _isGenerated ? 'Продолжить' : 'Связать аккаунт',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: (_isGenerated ||
                              _controller.text.trim().isNotEmpty)
                          ? Colors.black
                          : Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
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

String generateParentKey() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  String segment() =>
      List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
  return '${segment()}-${segment()}-${segment()}';
}
