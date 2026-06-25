import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../companion_copy.dart';
import '../models/kpi_models.dart';
import '../providers/safe_provider.dart';

const _green = Color(0xFF16FF76);
const _surfaceColor = Color(0xFF0D1016);

/// Открывает шит ввода KPI после успешного вклада «Спорт Тренировка».
/// [contributionId] — ID только что созданного вклада.
Future<void> showKpiEntrySheet({
  required BuildContext context,
  required SafeProvider safe,
  required KpiSkill skill,
  required KpiGoal goal,
  required String companionId,
  String? contributionId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _KpiEntrySheet(
      safe: safe,
      skill: skill,
      goal: goal,
      companionId: companionId,
      contributionId: contributionId,
    ),
  );
}

class _KpiEntrySheet extends StatefulWidget {
  const _KpiEntrySheet({
    required this.safe,
    required this.skill,
    required this.goal,
    required this.companionId,
    this.contributionId,
  });

  final SafeProvider safe;
  final KpiSkill skill;
  final KpiGoal goal;
  final String companionId;
  final String? contributionId;

  @override
  State<_KpiEntrySheet> createState() => _KpiEntrySheetState();
}

class _KpiEntrySheetState extends State<_KpiEntrySheet> {
  final _valueCtrl = TextEditingController();
  bool _saving = false;
  int? _awardedNc;

  @override
  void dispose() {
    _valueCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final v = double.tryParse(_valueCtrl.text.trim());
    if (v == null) return;
    setState(() => _saving = true);
    final nc = await widget.safe.saveKpiEntry(
      skillId: widget.skill.id,
      value: v,
      contributionId: widget.contributionId,
      companionId: widget.companionId,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _awardedNc = nc;
    });
    if (nc > 0) {
      await Future<void>.delayed(const Duration(milliseconds: 1800));
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _skip() async {
    await widget.safe.skipKpiEntry(
      skillId: widget.skill.id,
      companionId: widget.companionId,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final name = CompanionCopy.firstName(widget.companionId);

    if (_awardedNc != null && _awardedNc! > 0) {
      return _buildStreakReward(theme, bottomPad, name);
    }

    final targetStr = widget.goal.targetValue % 1 == 0
        ? widget.goal.targetValue.toInt().toString()
        : widget.goal.targetValue.toStringAsFixed(1);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0x3816FF76))),
        ),
        padding: EdgeInsets.fromLTRB(24, 20, 24, 16 + bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'KPI-Дневник',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.skill.name,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _green,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            _CompanionBubble(
              companionId: widget.companionId,
              name: name,
              message: 'Запиши результат сегодняшней тренировки. '
                  'Цель: $targetStr ${widget.skill.unit}.'
                  '${widget.skill.isDescending ? ' (меньше = лучше)' : ''}',
              theme: theme,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _valueCtrl,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.2),
                        fontWeight: FontWeight.w700,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.15)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.15)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _green),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    widget.skill.unit,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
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
                      'Записать',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF0D1016),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _saving ? null : _skip,
              child: Text(
                'Пропустить',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakReward(ThemeData theme, double bottomPad, String name) {
    return Container(
      decoration: const BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0x3816FF76))),
      ),
      padding: EdgeInsets.fromLTRB(24, 32, 24, 32 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🏆', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(
            'Стрик завершён!',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '+${_awardedNc!} NC заработано',
            style: theme.textTheme.titleMedium?.copyWith(
              color: _green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _CompanionBubble(
            companionId: widget.companionId,
            name: name,
            message: 'Чемп, ты это сделал! Стрик завершён — '
                '${_awardedNc!} NC уже на счёте. Продолжай в том же духе!',
            theme: theme,
          ),
        ],
      ),
    );
  }
}

class _CompanionBubble extends StatelessWidget {
  const _CompanionBubble({
    required this.companionId,
    required this.name,
    required this.message,
    required this.theme,
  });

  final String companionId;
  final String name;
  final String message;
  final ThemeData theme;

  static String _asset(String id) => id == 'nilli'
      ? 'assets/img/companion_nilli.jpg'
      : 'assets/img/companion_neil.jpg';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            _asset(companionId),
            width: 28,
            height: 28,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child:
                  const Center(child: Text('🦊', style: TextStyle(fontSize: 14))),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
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
                      color: Colors.white.withValues(alpha: 0.7),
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
