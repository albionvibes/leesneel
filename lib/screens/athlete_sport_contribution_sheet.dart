import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';

/// Одна строка календаря: событие и конкретный день недели.
typedef AthleteScheduleRow = ({SafeScheduleEvent event, int dayIndex});

const _surfaceColor = Color(0xFF0D1016);
const _green = Color(0xFF16FF76);

const _kContributionSuccessMessage =
    'Отличная работа, Чемп! Вклад зафиксирован и ожидает аудита у регулятора! Мы богатеем с каждым вкладом!';

/// Полноэкранное поздравление: конфетти, кубок и карточка с маскотом.
void showContributionSuccessCelebration(
  BuildContext context, {
  required String companionAssetPath,
  String message = _kContributionSuccessMessage,
  String heroEmoji = '🏆',
}) {
  final barrierLabel =
      Localizations.of<MaterialLocalizations>(
        context,
        MaterialLocalizations,
      )?.modalBarrierDismissLabel ??
      'Закрыть';
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: Colors.black,
    transitionDuration: Duration.zero,
    pageBuilder: (dialogContext, _, __) {
      return _ContributionSuccessOverlay(
        companionAssetPath: companionAssetPath,
        message: message,
        heroEmoji: heroEmoji,
        onDismiss: () => Navigator.of(dialogContext).pop(),
      );
    },
  );
}

class _ConfettiPiece {
  _ConfettiPiece({
    required this.angle,
    required this.speed,
    required this.spread,
    required this.color,
    required this.w,
    required this.h,
    required this.isRect,
    required this.rotation,
  });

  final double angle;
  final double speed;
  final double spread;
  final Color color;
  final double w;
  final double h;
  final bool isRect;
  final double rotation;
}

class _ConfettiBurstPainter extends CustomPainter {
  _ConfettiBurstPainter({required this.t, required this.particles});

  final double t;
  final List<_ConfettiPiece> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.28);
    for (final p in particles) {
      final dist = p.speed * t * size.shortestSide;
      final spread = 0.35 + 0.65 * p.spread;
      var x = origin.dx + math.cos(p.angle) * dist * spread;
      var y = origin.dy + math.sin(p.angle) * dist * spread + 180 * t * t;
      x = x.clamp(-40.0, size.width + 40);
      y = y.clamp(-40.0, size.height + 40);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + t * 3 * math.pi);
      final paint = Paint()..color = p.color;
      if (p.isRect) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h),
            const Radius.circular(1.2),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.w / 2, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiBurstPainter oldDelegate) {
    return oldDelegate.t != t;
  }
}

class _ContributionSuccessOverlay extends StatefulWidget {
  const _ContributionSuccessOverlay({
    required this.companionAssetPath,
    required this.message,
    required this.heroEmoji,
    required this.onDismiss,
  });

  final String companionAssetPath;
  final String message;
  final String heroEmoji;
  final VoidCallback onDismiss;

  @override
  State<_ContributionSuccessOverlay> createState() =>
      _ContributionSuccessOverlayState();
}

class _ContributionSuccessOverlayState
    extends State<_ContributionSuccessOverlay>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _doneButtonController;
  late final Animation<double> _doneFade;
  late final Animation<Offset> _doneSlide;
  late List<_ConfettiPiece> _particles;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _doneButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _doneFade = CurvedAnimation(
      parent: _doneButtonController,
      curve: Curves.easeOutCubic,
    );
    _doneSlide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _doneButtonController,
            curve: Curves.easeOutCubic,
          ),
        );
    final rnd = math.Random();
    const colors = [
      Color(0xFF00E5FF),
      Color(0xFFFF4FD8),
      Color(0xFFE8FF3D),
      Color(0xFF7CFF4A),
      Color(0xFF16FF76),
    ];
    _particles = List.generate(72, (i) {
      final angle = rnd.nextDouble() * 2 * math.pi;
      return _ConfettiPiece(
        angle: angle,
        speed: 0.35 + rnd.nextDouble() * 0.85,
        spread: rnd.nextDouble(),
        color: colors[i % colors.length].withOpacity(
          0.85 + rnd.nextDouble() * 0.15,
        ),
        w: 3 + rnd.nextDouble() * 5,
        h: 3 + rnd.nextDouble() * 7,
        isRect: rnd.nextBool(),
        rotation: rnd.nextDouble() * 2 * math.pi,
      );
    });
    _confettiController.forward().then((_) {
      if (mounted) _doneButtonController.forward();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _doneButtonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    const ctaOnGreen = Color(0xFF0D1016);

    return Material(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (_, __) {
                final curved = Curves.easeOutCubic.transform(
                  _confettiController.value,
                );
                return CustomPaint(
                  painter: _ConfettiBurstPainter(
                    t: curved,
                    particles: _particles,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.heroEmoji,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displayLarge?.copyWith(
                    height: 1,
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeesneelLayout.gutter,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D1016),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: green.withOpacity(0.75),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: green.withOpacity(0.28),
                          blurRadius: 18,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.asset(
                            widget.companionAssetPath,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => CircleAvatar(
                              radius: 28,
                              backgroundColor: green.withOpacity(0.2),
                              child: Icon(
                                Icons.pets_rounded,
                                color: green,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            widget.message,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              height: 1.38,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ListenableBuilder(
                  listenable: _doneButtonController,
                  builder: (context, child) => IgnorePointer(
                    ignoring: _doneButtonController.value < 0.05,
                    child: child,
                  ),
                  child: FadeTransition(
                    opacity: _doneFade,
                    child: SlideTransition(
                      position: _doneSlide,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: LeesneelLayout.gutter,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: green.withOpacity(0.22),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: widget.onDismiss,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: green,
                                foregroundColor: ctaOnGreen,
                                disabledBackgroundColor: green.withOpacity(0.4),
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 24,
                                ),
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(
                                'Готово',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: ctaOnGreen,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

/// Подписи дней для строк расписания атлета (общие со страницей списка).
const kAthleteScheduleDayLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

List<AthleteScheduleRow> buildAthleteScheduleRows(
  List<SafeScheduleEvent> events,
) {
  final out = <AthleteScheduleRow>[];
  for (final e in events) {
    final days = [...e.dayIndices]..sort();
    for (final d in days) {
      if (d >= 0 && d <= 6) {
        out.add((event: e, dayIndex: d));
      }
    }
  }
  out.sort((a, b) {
    final c = a.dayIndex.compareTo(b.dayIndex);
    if (c != 0) return c;
    final aM = a.event.hour * 60 + a.event.minute;
    final bM = b.event.hour * 60 + b.event.minute;
    return aM.compareTo(bM);
  });
  return out;
}

String formatAthleteScheduleTime(int hour, int minute) {
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

String depositCategoryTitle(
  List<DepositCategory> categories,
  String categoryId,
) {
  for (final c in categories) {
    if (c.id == categoryId) return c.title;
  }
  return 'Вклад';
}

IconData depositCategoryIcon(
  List<DepositCategory> categories,
  String categoryId,
) {
  for (final c in categories) {
    if (c.id == categoryId) return c.icon;
  }
  return Icons.event_rounded;
}

/// Форма подтверждения: название события, награда, фото.
///
/// [SafeProvider] передаётся в тело шита явно: overlay modal sheet не всегда
/// видит [InheritedWidget] от route родителя.
void showAthleteSportContributionConfirmSheet(
  BuildContext context, {
  required AthleteScheduleRow row,
  required List<DepositCategory> categories,
  VoidCallback? onContributionConfirmed,
}) {
  final safe = context.read<SafeProvider>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _SportContributionConfirmBody(
        row: row,
        categories: categories,
        safe: safe,
        onContributionConfirmed: onContributionConfirmed,
      ),
    ),
  );
}

class _SportContributionConfirmBody extends StatefulWidget {
  const _SportContributionConfirmBody({
    required this.row,
    required this.categories,
    required this.safe,
    this.onContributionConfirmed,
  });

  final AthleteScheduleRow row;
  final List<DepositCategory> categories;
  final SafeProvider safe;
  final VoidCallback? onContributionConfirmed;

  @override
  State<_SportContributionConfirmBody> createState() =>
      _SportContributionConfirmBodyState();
}

class _SportContributionConfirmBodyState
    extends State<_SportContributionConfirmBody> {
  String? _imagePath;
  bool _submitting = false;

  SafeScheduleEvent get _event => widget.row.event;

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 88,
      );
      if (xFile != null && mounted) {
        setState(() => _imagePath = xFile.path);
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final msg = e.message ?? e.code;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Не удалось открыть галерею${msg.isNotEmpty ? ': $msg' : ''}. '
            'Проверь разрешения в настройках устройства.',
          ),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_imagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Добавь фото, чтобы подтвердить выполнение.'),
        ),
      );
      return;
    }
    final nav = Navigator.of(context);
    final safe = widget.safe;
    setState(() => _submitting = true);
    final queued = await safe.markScheduleSlotPhotoUploaded(
      widget.row.event,
      widget.row.dayIndex,
      proofImagePath: _imagePath!,
    );
    if (!queued) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Не удалось отправить на аудит: вклад уже в очереди, слот не найден '
            'в графике или не удалось сохранить фото. Попробуй другое фото или обнови экран.',
          ),
        ),
      );
      return;
    }
    final next = safe.data.pendingDepositsCount + 1;
    await safe.updateCounts(pendingDepositsCount: next);
    if (!mounted) return;
    setState(() => _submitting = false);
    nav.pop();
    widget.onContributionConfirmed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: _green.withOpacity(0.22)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          LeesneelLayout.gutter,
          12,
          LeesneelLayout.gutter,
          16 + bottomPad,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: const Icon(Icons.close_rounded),
                color: Colors.white.withOpacity(0.8),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Событие',
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white.withOpacity(0.5),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _event.subcategoryTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${depositCategoryTitle(widget.categories, _event.categoryId)} · ${kAthleteScheduleDayLabels[widget.row.dayIndex]} · ${formatAthleteScheduleTime(_event.hour, _event.minute)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Подтверждение вклада',
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white.withOpacity(0.5),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  height: _imagePath != null ? null : 140,
                  constraints: const BoxConstraints(minHeight: 120),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.22)),
                  ),
                  child: _imagePath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(_imagePath!),
                            fit: BoxFit.cover,
                            height: 180,
                            width: double.infinity,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.upload_file_rounded,
                              size: 36,
                              color: Colors.white.withOpacity(0.45),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Нажми, чтобы выбрать фото с устройства',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withOpacity(0.55),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            if (_imagePath != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _pickImage,                  style: TextButton.styleFrom(
                    foregroundColor: green,
                    minimumSize: const Size.fromHeight(40),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                  ),                  child: Text(
                    'Выбрать другое фото',
                    style: theme.textTheme.labelLarge?.copyWith(color: green),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Потенциальная награда',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withOpacity(0.55),
                      ),
                    ),
                  ),
                  Text(
                    '${widget.safe.effectiveRewardForContribution(_event.rewardMH)} МН',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: const Color(0xFF0D1016),
                  disabledBackgroundColor: green.withOpacity(0.4),
                  minimumSize: const Size.fromHeight(48),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 24,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                  textStyle: theme.textTheme.labelLarge,
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0D1016),
                        ),
                      )
                    : Text(
                        'Подтвердить вклад',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: const Color(0xFF0D1016),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
