import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../companion_copy.dart';
import '../models/kpi_models.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';

const _green = Color(0xFF16FF76);
const _surfaceColor = Color(0xFF0D1016);

/// Открывает шит предложения смены цели KPI.
/// [proposedBy]: 'athlete' или 'regulator'.
Future<void> showKpiGoalChangeSheet({
  required BuildContext context,
  required SafeProvider safe,
  required KpiSkill skill,
  required KpiGoal currentGoal,
  required String proposedBy,
  required String proposerName,
  required String companionId,
  KpiGoalChangeRequest? pendingRequest,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _KpiGoalChangeSheet(
      safe: safe,
      skill: skill,
      currentGoal: currentGoal,
      proposedBy: proposedBy,
      proposerName: proposerName,
      companionId: companionId,
      pendingRequest: pendingRequest,
    ),
  );
}

class _KpiGoalChangeSheet extends StatefulWidget {
  const _KpiGoalChangeSheet({
    required this.safe,
    required this.skill,
    required this.currentGoal,
    required this.proposedBy,
    required this.proposerName,
    required this.companionId,
    this.pendingRequest,
  });

  final SafeProvider safe;
  final KpiSkill skill;
  final KpiGoal currentGoal;
  final String proposedBy;
  final String proposerName;
  final String companionId;
  final KpiGoalChangeRequest? pendingRequest;

  @override
  State<_KpiGoalChangeSheet> createState() => _KpiGoalChangeSheetState();
}

class _KpiGoalChangeSheetState extends State<_KpiGoalChangeSheet> {
  final _newTargetCtrl = TextEditingController();
  bool _saving = false;
  bool _done = false;

  @override
  void dispose() {
    _newTargetCtrl.dispose();
    super.dispose();
  }

  bool get _isViewing => widget.pendingRequest != null;

  Future<void> _proposeChange() async {
    final v = double.tryParse(_newTargetCtrl.text.trim());
    if (v == null) return;
    setState(() => _saving = true);
    await widget.safe.proposeKpiGoalChange(
      skillId: widget.skill.id,
      newTargetValue: v,
      proposedBy: widget.proposedBy,
      proposerName: widget.proposerName,
      otherCompanionId: widget.companionId,
      unit: widget.skill.unit,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _done = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _accept() async {
    if (widget.pendingRequest == null) return;
    setState(() => _saving = true);
    await widget.safe.acceptKpiGoalChange(
      requestId: widget.pendingRequest!.id,
      companionId: widget.companionId,
      unit: widget.skill.unit,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _reject() async {
    if (widget.pendingRequest == null) return;
    await widget.safe.rejectKpiGoalChange(requestId: widget.pendingRequest!.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final name = CompanionCopy.firstName(widget.companionId);

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
              _isViewing ? 'Запрос на смену цели' : 'Предложить новую цель',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.skill.name,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: _green, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildCompanionLine(theme, name),
            const SizedBox(height: 20),
            _buildCurrentGoalRow(theme),
            const SizedBox(height: 16),
            if (_isViewing) ...[
              _buildProposedRow(theme),
              const SizedBox(height: 24),
              _buildAcceptRejectButtons(theme),
            ] else if (_done) ...[
              _buildDoneState(theme),
            ] else ...[
              _buildNewTargetField(theme),
              const SizedBox(height: 20),
              _buildProposeButton(theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompanionLine(ThemeData theme, String name) {
    String message;
    if (_isViewing) {
      final req = widget.pendingRequest!;
      final proposer = req.proposedBy == 'athlete' ? 'Спортсмен' : 'Родитель';
      message = '$proposer предлагает изменить цель. Посмотри и реши.';
    } else {
      message = 'Текущая цель больше не актуальна? '
          'Предложи изменение — другая сторона увидит запрос.';
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            widget.companionId == 'nilli'
                ? 'assets/img/companion_nilli.jpg'
                : 'assets/img/companion_neil.jpg',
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

  Widget _buildCurrentGoalRow(ThemeData theme) {
    final t = widget.currentGoal.targetValue;
    final tStr = t % 1 == 0 ? t.toInt().toString() : t.toStringAsFixed(1);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Текущая цель',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
          Text(
            '$tStr ${widget.skill.unit}',
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProposedRow(ThemeData theme) {
    final v = widget.pendingRequest!.newTargetValue;
    final vStr = v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Новая цель',
              style: theme.textTheme.bodySmall?.copyWith(
                color: _green.withValues(alpha: 0.8),
              ),
            ),
          ),
          Text(
            '$vStr ${widget.skill.unit}',
            style: theme.textTheme.titleSmall?.copyWith(
              color: _green,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewTargetField(ThemeData theme) {
    return TextField(
      controller: _newTargetCtrl,
      autofocus: true,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Новая цель (${widget.skill.unit})',
        labelStyle:
            TextStyle(color: Colors.white.withValues(alpha: 0.5)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _green),
        ),
      ),
    );
  }

  Widget _buildProposeButton(ThemeData theme) {
    return ElevatedButton(
      onPressed: _saving ? null : _proposeChange,
      style: ElevatedButton.styleFrom(
        backgroundColor: _green,
        foregroundColor: const Color(0xFF0D1016),
        disabledBackgroundColor: _green.withValues(alpha: 0.3),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
              'Отправить запрос',
              style: theme.textTheme.titleSmall?.copyWith(
                color: const Color(0xFF0D1016),
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }

  Widget _buildAcceptRejectButtons(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _saving ? null : _reject,
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Отклонить',
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _saving ? null : _accept,
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: const Color(0xFF0D1016),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF0D1016),
                    ),
                  )
                : Text(
                    'Принять',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF0D1016),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDoneState(ThemeData theme) {
    return Center(
      child: Column(
        children: [
          const Text('✅', style: TextStyle(fontSize: 36)),
          const SizedBox(height: 8),
          Text(
            'Запрос отправлен',
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
