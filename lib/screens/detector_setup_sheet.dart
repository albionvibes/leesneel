import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/glass_card.dart';

/// Открывает шит настройки Детектора транзакций.
///
/// [safeProvider] и [companionIdOverride] передаются из экранов (например,
/// DetectorDetailScreen), где провайдеры недоступны через context.read.
Future<void> showDetectorSetupSheet({
  required BuildContext context,
  required AttentionConfig? existingConfig,
  SafeProvider? safeProvider,
  String? companionIdOverride,
}) {
  final safe = safeProvider ?? context.read<SafeProvider>();
  final companionId =
      companionIdOverride ?? context.read<UserProvider>().profile?.companionId ?? 'neil';
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DetectorSetupSheet(
      existingConfig: existingConfig,
      safe: safe,
      companionId: companionId,
    ),
  );
}

class _DetectorSetupSheet extends StatefulWidget {
  const _DetectorSetupSheet({
    required this.existingConfig,
    required this.safe,
    required this.companionId,
  });

  final AttentionConfig? existingConfig;
  final String companionId;
  final SafeProvider safe;

  @override
  State<_DetectorSetupSheet> createState() => _DetectorSetupSheetState();
}

class _DetectorSetupSheetState extends State<_DetectorSetupSheet> {
  late int _dailyNc;
  late int _streakLength;
  late int _streakRewardNc;
  late int _notifHour;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.existingConfig;
    _dailyNc = c?.dailyNc ?? 3;
    _streakLength = c?.streakLength ?? 7;
    _streakRewardNc = c?.streakRewardNc ?? 50;
    _notifHour = c?.notificationHour ?? 20;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final isEditing = widget.existingConfig != null;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0F1642),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          controller: scrollCtrl,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Нил / Нилли — объясняет ценность
              _SetupCompanionHeader(
                companionId: widget.companionId,
                isEditing: isEditing,
                green: green,
                theme: theme,
              ),
              const SizedBox(height: 20),
              const SizedBox(height: 28),

              // NC за чекин
              _SectionLabel(label: 'NC за один чекин'),
              const SizedBox(height: 8),
              _StepperRow(
                value: _dailyNc,
                min: 1,
                max: 20,
                onChanged: (v) => setState(() => _dailyNc = v),
                suffix: 'NC',
                green: green,
              ),
              const SizedBox(height: 20),

              // Длина стрика
              _SectionLabel(label: 'Длина стрика'),
              const SizedBox(height: 8),
              _StepperRow(
                value: _streakLength,
                min: 3,
                max: 30,
                onChanged: (v) => setState(() => _streakLength = v),
                suffix: 'дней',
                green: green,
              ),
              const SizedBox(height: 20),

              // Бонус за стрик
              _SectionLabel(label: 'Бонус за стрик'),
              const SizedBox(height: 8),
              _StepperRow(
                value: _streakRewardNc,
                min: 0,
                max: 500,
                step: 5,
                onChanged: (v) => setState(() => _streakRewardNc = v),
                suffix: 'NC',
                green: green,
              ),
              const SizedBox(height: 20),

              // Время напоминания
              _SectionLabel(label: 'Во сколько напоминать чемпу заполнить детектор?'),
              const SizedBox(height: 8),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_outlined,
                      color: Colors.white.withValues(alpha: 0.5),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${_notifHour.toString().padLeft(2, '0')}:00',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Row(
                      children: [18, 19, 20, 21, 22]
                          .map(
                            (h) => GestureDetector(
                              onTap: () => setState(() => _notifHour = h),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _notifHour == h
                                      ? green.withValues(alpha: 0.25)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _notifHour == h
                                        ? green.withValues(alpha: 0.6)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(
                                  '$h',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: _notifHour == h
                                        ? green
                                        : Colors.white.withValues(alpha: 0.5),
                                    fontWeight: _notifHour == h
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),

              // Кнопка: активировать / сохранить
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: const Color(0xFF080D2A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: const Color(0xFF080D2A),
                          ),
                        )
                      : Text(
                          isEditing ? 'Сохранить настройки' : 'Активировать Детектор',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: const Color(0xFF080D2A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),

              if (isEditing) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.withValues(alpha: 0.7),
                    ),
                    onPressed: _saving ? null : _deactivate,
                    child: Text(
                      'Деактивировать Детектор',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.red.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final config = AttentionConfig(
        dailyNc: _dailyNc,
        streakLength: _streakLength,
        streakRewardNc: _streakRewardNc,
        notificationHour: _notifHour,
      );
      await widget.safe.activateDetector(config);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deactivate() async {
    setState(() => _saving = true);
    try {
      await widget.safe.deactivateDetector();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

// ─── Компаньон-шапка ─────────────────────────────────────────────────────────

class _SetupCompanionHeader extends StatelessWidget {
  const _SetupCompanionHeader({
    required this.companionId,
    required this.isEditing,
    required this.green,
    required this.theme,
  });

  final String companionId;
  final bool isEditing;
  final Color green;
  final ThemeData theme;

  static String _assetPath(String id) =>
      id == 'nilli' ? 'assets/img/companion_nilli.jpg' : 'assets/img/companion_neil.jpg';

  @override
  Widget build(BuildContext context) {
    final name = CompanionCopy.firstName(companionId);
    const message = 'Мы платим только туда, куда уходит наше внимание. '
        'Отследите куда вы с чемпом платите своим вниманием: себе или покупаете всякую фигню?';

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              _assetPath(companionId),
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(child: Text('🦊', style: TextStyle(fontSize: 18))),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Вспомогательные виджеты ────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Colors.white.withValues(alpha: 0.55),
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.suffix,
    required this.green,
    this.step = 1,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String suffix;
  final Color green;
  final int step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _StepBtn(
            icon: Icons.remove_rounded,
            onTap: value > min ? () => onChanged((value - step).clamp(min, max)) : null,
            green: green,
          ),
          Expanded(
            child: Center(
              child: Text(
                '$value $suffix',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          _StepBtn(
            icon: Icons.add_rounded,
            onTap: value < max ? () => onChanged((value + step).clamp(min, max)) : null,
            green: green,
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap, required this.green});

  final IconData icon;
  final VoidCallback? onTap;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: enabled ? green.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: enabled ? green : Colors.white.withValues(alpha: 0.2),
          size: 20,
        ),
      ),
    );
  }
}
