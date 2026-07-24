import 'package:flutter_test/flutter_test.dart';

import 'package:leesneel/models/safe_dashboard_data.dart';
import 'package:leesneel/notifications/yesterday_completion_stats.dart';

SafeScheduleEvent _event({required int dayIndex}) => SafeScheduleEvent(
      dayIndices: [dayIndex],
      categoryId: 'sport',
      subcategoryTitle: 'Тренировка',
      hour: 8,
      minute: 0,
      rewardMH: 10,
    );

int _dayIndexOf(DateTime date) {
  final weekday = date.weekday;
  return weekday == DateTime.sunday ? 6 : weekday - 1;
}

void main() {
  final today = DateTime.now();
  final target = DateTime(today.year, today.month, today.day)
      .subtract(const Duration(days: 1));
  final dayIndex = _dayIndexOf(target);

  group('YesterdayCompletionStats.compute (SPO-160)', () {
    test('rejected submission on the date is NOT counted as completed', () {
      final event = _event(dayIndex: dayIndex);
      final slotKey = event.scheduleSlotKey(dayIndex);
      final entry = AuditHistoryEntry(
        categoryId: event.categoryId,
        subcategoryTitle: event.subcategoryTitle,
        dayIndex: dayIndex,
        hour: event.hour,
        minute: event.minute,
        rewardMH: event.rewardMH,
        submittedAtIso: target.toIso8601String(),
        decidedAtIso: target.toIso8601String(),
        decision: AuditDecision.rejected,
      );
      final data = SafeDashboardData(
        scheduleEvents: [event],
        auditHistory: [entry],
      );

      final stats = YesterdayCompletionStats.compute(data, forDate: target);

      expect(stats, isNotNull);
      expect(stats!.plannedCount, 1);
      expect(stats.completedCount, 0);
      expect(stats.completionPercent, 0);
      expect(slotKey, isNotEmpty);
    });

    test('approved submission on the date IS counted as completed', () {
      final event = _event(dayIndex: dayIndex);
      final entry = AuditHistoryEntry(
        categoryId: event.categoryId,
        subcategoryTitle: event.subcategoryTitle,
        dayIndex: dayIndex,
        hour: event.hour,
        minute: event.minute,
        rewardMH: event.rewardMH,
        submittedAtIso: target.toIso8601String(),
        decidedAtIso: target.toIso8601String(),
        decision: AuditDecision.approved,
      );
      final data = SafeDashboardData(
        scheduleEvents: [event],
        auditHistory: [entry],
      );

      final stats = YesterdayCompletionStats.compute(data, forDate: target);

      expect(stats!.completedCount, 1);
      expect(stats.completionPercent, 100);
    });

    test(
        'approved but decided a day later still counts via submittedAtIso match',
        () {
      final event = _event(dayIndex: dayIndex);
      final decidedNextDay = target.add(const Duration(days: 1));
      final entry = AuditHistoryEntry(
        categoryId: event.categoryId,
        subcategoryTitle: event.subcategoryTitle,
        dayIndex: dayIndex,
        hour: event.hour,
        minute: event.minute,
        rewardMH: event.rewardMH,
        submittedAtIso: target.toIso8601String(),
        decidedAtIso: decidedNextDay.toIso8601String(),
        decision: AuditDecision.approved,
      );
      final data = SafeDashboardData(
        scheduleEvents: [event],
        auditHistory: [entry],
      );

      final stats = YesterdayCompletionStats.compute(data, forDate: target);

      expect(stats!.completedCount, 1);
    });

    test('pending (not yet decided) upload still counts as completed', () {
      final event = _event(dayIndex: dayIndex);
      final baseKey = event.scheduleSlotKey(dayIndex);
      final micros = target.add(const Duration(hours: 9)).microsecondsSinceEpoch;
      final pendingKey = '$baseKey\x1f$micros';
      final data = SafeDashboardData(
        scheduleEvents: [event],
        scheduleSlotPhotoUploadedKeys: [pendingKey],
      );

      final stats = YesterdayCompletionStats.compute(data, forDate: target);

      expect(stats!.completedCount, 1);
    });

    test('no scheduled events for the date returns null', () {
      final data = SafeDashboardData(scheduleEvents: const []);

      final stats = YesterdayCompletionStats.compute(data, forDate: target);

      expect(stats, isNull);
    });
  });
}
