import 'package:flutter/material.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../widgets/leesneel_content_inset.dart';
import '../widgets/dots_indicator.dart';
import 'account_linking_page.dart';

/// 2/6 — Выбор компаньона (Нил/Нилли) и ввод имени.
class CompanionSelectionPage extends StatefulWidget {
  const CompanionSelectionPage({
    super.key,
    required this.data,
  });

  final OnboardingData data;

  @override
  State<CompanionSelectionPage> createState() => _CompanionSelectionPageState();
}

class _CompanionSelectionPageState extends State<CompanionSelectionPage> {
  String? _selectedCompanionId;
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    final isContinueEnabled =
        _selectedCompanionId != null && _nameController.text.trim().isNotEmpty;
    final isAthlete = widget.data.role == AppRole.athlete;
    final nameQuestion = isAthlete
        ? (_selectedCompanionId == 'nilli'
            ? 'Как тебя зовут, Чемпионка?'
            : 'Как тебя зовут, Чемпион?')
        : 'Как зовут родителя Чемпиона?';
    final nameHint = isAthlete ? 'Твоё имя' : 'Имя родителя';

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
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 16),
              const DotsIndicator(activeIndex: 1, count: 6),
              const SizedBox(height: 40),
              Text(
                'Выбери своего напарника',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Для роли ${widget.data.roleTitle.toLowerCase()}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.64),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _CompanionCard(
                      id: 'neil',
                      name: 'Нил (Лис)',
                      description: 'Твой проводник по прогрессу',
                      assetPath: 'assets/img/companion_neil.jpg',
                      isSelected: _selectedCompanionId == 'neil',
                      onTap: () {
                        setState(() {
                          _selectedCompanionId = 'neil';
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _CompanionCard(
                      id: 'nilli',
                      name: 'Нилли (Лисица)',
                      description: 'Твоя поддержка на дистанции',
                      assetPath: 'assets/img/companion_nilli.jpg',
                      isSelected: _selectedCompanionId == 'nilli',
                      onTap: () {
                        setState(() {
                          _selectedCompanionId = 'nilli';
                        });
                      },
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  nameQuestion,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: nameHint,
                  hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF0D1016),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isContinueEnabled ? green : Colors.white.withOpacity(0.08),
                    elevation: isContinueEnabled ? 4 : 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: isContinueEnabled
                      ? () {
                          final name = _nameController.text.trim();
                          final companionId = _selectedCompanionId!;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AccountLinkingPage(
                                data: widget.data.copyWith(
                                  displayName: name,
                                  companionId: companionId,
                                ),
                              ),
                            ),
                          );
                        }
                      : null,
                  child: Text(
                    'Продолжить',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isContinueEnabled ? Colors.black : Colors.white70,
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

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({
    required this.id,
    required this.name,
    required this.description,
    required this.assetPath,
    required this.isSelected,
    required this.onTap,
  });

  final String id;
  final String name;
  final String description;
  final String assetPath;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0D1016),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? green : Colors.white.withOpacity(0.12),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: green.withOpacity(0.35),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.7),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.person_rounded,
                  color: Colors.white.withOpacity(0.4),
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.64),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
