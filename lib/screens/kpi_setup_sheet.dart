import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../data/kpi_preset_skills.dart';
import '../models/kpi_models.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../theme/leesneel_layout.dart';
import '../widgets/glass_card.dart';

const _surfaceColor = Color(0xFF0D1016);
const _green = Color(0xFF16FF76);

/// Открывает 2-шаговый шит настройки KPI-Дневника (только для родителя).
Future<void> showKpiSetupSheet({required BuildContext context}) {
  final safe = context.read<SafeProvider>();
  final profile = context.read<UserProvider>().profile;
  final companionId = profile?.companionId ?? 'neil';
  final sportId = profile?.sportId;
  final parentName = profile?.displayName ?? 'Родитель';

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _KpiSetupSheet(
      safe: safe,
      companionId: companionId,
      sportId: sportId,
      parentName: parentName,
    ),
  );
}

// ─── Шит ────────────────────────────────────────────────────────────────────

class _KpiSetupSheet extends StatefulWidget {
  const _KpiSetupSheet({
    required this.safe,
    required this.companionId,
    required this.sportId,
    required this.parentName,
  });

  final SafeProvider safe;
  final String companionId;
  final String? sportId;
  final String parentName;

  @override
  State<_KpiSetupSheet> createState() => _KpiSetupSheetState();
}

class _KpiSetupSheetState extends State<_KpiSetupSheet> {
  int _step = 0;
  final List<KpiSkillTemplate> _selected = [];

  // Кастомный навык
  bool _showCustomForm = false;
  final _customNameCtrl = TextEditingController();
  final _customUnitCtrl = TextEditingController();
  bool _customDescending = false;

  // Шаг 2: цели (по одной на каждый выбранный навык)
  final List<TextEditingController> _targetCtrl = [];
  final List<int> _streakLengths = [];
  final List<TextEditingController> _rewardCtrl = [];

  bool _saving = false;

  @override
  void dispose() {
    _customNameCtrl.dispose();
    _customUnitCtrl.dispose();
    for (final c in _targetCtrl) {
      c.dispose();
    }
    for (final c in _rewardCtrl) {
      c.dispose();
    }
    super.dispose();
  }

  List<KpiSkillTemplate> get _presets => KpiPresetSkills.forSport(widget.sportId);

  void _togglePreset(KpiSkillTemplate t) {
    setState(() {
      if (_selected.any((s) => s.name == t.name)) {
        _selected.removeWhere((s) => s.name == t.name);
      } else if (_selected.length < 2) {
        _selected.add(t);
      }
    });
  }

  void _addCustomSkill() {
    final name = _customNameCtrl.text.trim();
    final unit = _customUnitCtrl.text.trim();
    if (name.isEmpty || unit.isEmpty) return;
    if (_selected.length >= 2) return;
    setState(() {
      _selected.add(KpiSkillTemplate(
        name: name,
        unit: unit,
        isDescending: _customDescending,
      ));
      _customNameCtrl.clear();
      _customUnitCtrl.clear();
      _customDescending = false;
      _showCustomForm = false;
    });
  }

  void _goToStep2() {
    if (_selected.isEmpty) return;
    _targetCtrl.clear();
    _streakLengths.clear();
    _rewardCtrl.clear();
    for (var i = 0; i < _selected.length; i++) {
      _targetCtrl.add(TextEditingController());
      _streakLengths.add(3);
      _rewardCtrl.add(TextEditingController());
    }
    setState(() => _step = 1);
  }

  Future<void> _activate() async {
    for (var i = 0; i < _selected.length; i++) {
      if (_targetCtrl[i].text.trim().isEmpty ||
          _rewardCtrl[i].text.trim().isEmpty) {
        return;
      }
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final skills = <KpiSkill>[];
    final goals = <KpiGoal>[];
    for (var i = 0; i < _selected.length; i++) {
      final t = _selected[i];
      final skillId = '${t.name}_${now.millisecondsSinceEpoch}_$i';
      skills.add(KpiSkill(
        id: skillId,
        name: t.name,
        unit: t.unit,
        isDescending: t.isDescending,
        isCustom: !_presets.any((p) => p.name == t.name),
        createdAt: now,
      ));
      goals.add(KpiGoal(
        id: 'goal_${skillId}',
        skillId: skillId,
        targetValue: double.tryParse(_targetCtrl[i].text.trim()) ?? 0,
        streakLength: _streakLengths[i],
        streakRewardNc: int.tryParse(_rewardCtrl[i].text.trim()) ?? 0,
        createdAt: now,
      ));
    }
    await widget.safe.activateKpiDiary(
      skills: skills,
      goals: goals,
      athleteName: widget.parentName,
      athleteCompanionId: widget.companionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0x3816FF76))),
        ),
        child: SingleChildScrollView(
          controller: scrollCtrl,
          padding: EdgeInsets.fromLTRB(
            LeesneelLayout.gutter,
            20,
            LeesneelLayout.gutter,
            16 + bottomPad,
          ),
          child: _step == 0 ? _buildStep1() : _buildStep2(),
        ),
      ),
    );
  }

  // ─── Шаг 1: выбор навыка ─────────────────────────────────────────────────

  Widget _buildStep1() {
    final theme = Theme.of(context);
    final name = CompanionCopy.firstName(widget.companionId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DragHandle(),
        const SizedBox(height: 12),
        Text(
          'KPI-Дневник',
          style: theme.textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Шаг 1 из 2 — Выбери навык (максимум 2)',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.5)),
        ),
        const SizedBox(height: 16),
        _CompanionBubble(
          companionId: widget.companionId,
          name: name,
          message: 'Выбери навык, который хочешь отслеживать. '
              'Ребёнок будет вводить одно число после каждой тренировки — '
              'и через месяц вы оба увидите настоящий прогресс.',
        ),
        const SizedBox(height: 20),
        if (_presets.isNotEmpty) ...[
          Text(
            'Навыки для вашего вида спорта',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 10),
          ..._presets.map((t) {
            final checked = _selected.any((s) => s.name == t.name);
            final disabled = !checked && _selected.length >= 2;
            return _SkillCheckTile(
              template: t,
              checked: checked,
              disabled: disabled,
              onTap: disabled ? null : () => _togglePreset(t),
            );
          }),
          const SizedBox(height: 16),
        ],
        if (_selected.length < 2) ...[
          OutlinedButton.icon(
            onPressed: () => setState(() => _showCustomForm = !_showCustomForm),
            icon: Icon(Icons.add_rounded, color: _green, size: 18),
            label: Text(
              '+ Свой навык',
              style: theme.textTheme.labelLarge?.copyWith(color: _green),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _green.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_showCustomForm) ...[
            const SizedBox(height: 12),
            _buildCustomSkillForm(theme),
          ],
          const SizedBox(height: 12),
        ],
        if (_selected.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...List.generate(_selected.length, (i) => Chip(
            label: Text(
              _selected[i].name,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: const Color(0xFF0D1016)),
            ),
            backgroundColor: _green,
            deleteIconColor: const Color(0xFF0D1016),
            onDeleted: () => setState(() => _selected.removeAt(i)),
          )),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _selected.isEmpty ? null : _goToStep2,
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: const Color(0xFF0D1016),
              disabledBackgroundColor: _green.withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: Text(
              'Далее',
              style: theme.textTheme.titleSmall?.copyWith(
                color: const Color(0xFF0D1016),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomSkillForm(ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _customNameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration('Название навыка'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _customUnitCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration('Единица (шт., сек., км...)'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Switch(
                value: _customDescending,
                onChanged: (v) => setState(() => _customDescending = v),
                activeColor: _green,
              ),
              const SizedBox(width: 8),
              Text(
                'Меньше = лучше',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _addCustomSkill,
            child: Text(
              'Добавить',
              style: theme.textTheme.labelLarge?.copyWith(color: _green),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Шаг 2: цель и награда ───────────────────────────────────────────────

  Widget _buildStep2() {
    final theme = Theme.of(context);
    final name = CompanionCopy.firstName(widget.companionId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DragHandle(),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => setState(() => _step = 0),
            ),
            Expanded(
              child: Text(
                'KPI-Дневник',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Text(
          'Шаг 2 из 2 — Установи цель и награду',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.5)),
        ),
        const SizedBox(height: 16),
        _CompanionBubble(
          companionId: widget.companionId,
          name: name,
          message: 'Поставь реалистичную цель — немного выше текущего уровня. '
              'Стрик и награда создают мотивацию без давления.',
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < _selected.length; i++) ...[
          if (_selected.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _selected[i].name,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: _green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          _buildGoalBlock(theme, i),
          const SizedBox(height: 20),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _activate,
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: const Color(0xFF0D1016),
              disabledBackgroundColor: _green.withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF0D1016),
                    ),
                  )
                : Text(
                    'Активировать',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: const Color(0xFF0D1016),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalBlock(ThemeData theme, int i) {
    final skill = _selected[i];
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Цель (${skill.unit})',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _targetCtrl[i],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: const TextStyle(color: Colors.white),
            decoration:
                _inputDecoration('Например: 15'),
          ),
          const SizedBox(height: 16),
          Text(
            'Тренировок подряд для награды',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 6),
          _Stepper(
            value: _streakLengths[i],
            min: 2,
            max: 10,
            onChanged: (v) => setState(() => _streakLengths[i] = v),
          ),
          const SizedBox(height: 16),
          Text(
            'Награда (NC)',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _rewardCtrl[i],
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration('Например: 40'),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 14),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _green),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      );
}

// ─── Вспомогательные виджеты ────────────────────────────────────────────────

class _DragHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
}

class _CompanionBubble extends StatelessWidget {
  const _CompanionBubble({
    required this.companionId,
    required this.name,
    required this.message,
  });

  final String companionId;
  final String name;
  final String message;

  static String _asset(String id) => id == 'nilli'
      ? 'assets/img/companion_nilli.jpg'
      : 'assets/img/companion_neil.jpg';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            _asset(companionId),
            width: 32,
            height: 32,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 16))),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '$name: ',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.65),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SkillCheckTile extends StatelessWidget {
  const _SkillCheckTile({
    required this.template,
    required this.checked,
    required this.disabled,
    this.onTap,
  });

  final KpiSkillTemplate template;
  final bool checked;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: checked
              ? _green.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: checked
                ? _green.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    template.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: disabled
                          ? Colors.white.withValues(alpha: 0.3)
                          : Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    template.isDescending
                        ? '${template.unit} · меньше = лучше'
                        : template.unit,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
            if (checked)
              Icon(Icons.check_circle_rounded, color: _green, size: 20)
            else
              Icon(
                Icons.radio_button_unchecked_rounded,
                color: Colors.white.withValues(alpha: disabled ? 0.15 : 0.3),
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _StepBtn(
          icon: Icons.remove_rounded,
          onTap: value > min ? () => onChanged(value - 1) : null,
        ),
        const SizedBox(width: 12),
        Text(
          '$value',
          style: theme.textTheme.titleMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 12),
        _StepBtn(
          icon: Icons.add_rounded,
          onTap: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: onTap != null
                ? _green.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: onTap != null
                  ? _green.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Icon(
            icon,
            color: onTap != null
                ? _green
                : Colors.white.withValues(alpha: 0.2),
            size: 18,
          ),
        ),
      );
}
