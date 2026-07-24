import '../models/safe_dashboard_data.dart';

/// Результат подсчёта выполнения плановых вкладов за календарный день.
class YesterdayCompletionStats {
  const YesterdayCompletionStats({
    required this.forDate,
    required this.plannedCount,
    required this.completedCount,
  });

  final DateTime forDate;
  final int plannedCount;
  final int completedCount;

  int get completionPercent => plannedCount == 0
      ? 0
      : ((completedCount * 100) / plannedCount).round().clamp(0, 100);

  /// План на [forDate] (календарь / день недели) и факт подтверждённых или отправленных вкладов.
  static YesterdayCompletionStats? compute(
    SafeDashboardData data, {
    required DateTime forDate,
  }) {
    final dayOnly = DateTime(forDate.year, forDate.month, forDate.day);
    final dayIndex = _dayIndexFromDate(dayOnly);
    final plannedKeys = <String>{};

    for (final event in data.scheduleEvents) {
      if (!event.dayIndices.contains(dayIndex)) continue;
      plannedKeys.add(event.scheduleSlotKey(dayIndex));
    }

    if (plannedKeys.isEmpty) return null;

    var completed = 0;
    for (final slotKey in plannedKeys) {
      if (_isSlotCompletedForDate(data, slotBaseKey: slotKey, onDate: dayOnly)) {
        completed++;
      }
    }

    return YesterdayCompletionStats(
      forDate: dayOnly,
      plannedCount: plannedKeys.length,
      completedCount: completed,
    );
  }

  /// Выполнен = подтверждён регулятором (по дате решения или дате отправки)
  /// либо ещё ожидает решения (отправлен на аудит, но не отклонён).
  static bool _isSlotCompletedForDate(
    SafeDashboardData data, {
    required String slotBaseKey,
    required DateTime onDate,
  }) {
    for (final entry in data.auditHistory) {
      if (!_entryMatchesSlotKey(entry, slotBaseKey)) continue;
      if (entry.decision != AuditDecision.approved) continue;

      final decided = _localDateFromIso(entry.decidedAtIso);
      if (decided == onDate) return true;

      final submitted = _localDateFromIso(entry.submittedAtIso);
      if (submitted == onDate) return true;
    }

    for (final pendingKey in data.scheduleSlotPhotoUploadedKeys) {
      if (!_pendingKeyMatchesSlot(pendingKey, slotBaseKey)) continue;
      final submitted = _localDateFromIso(_submittedAtIsoFromPendingKey(pendingKey));
      if (submitted == onDate) return true;
    }

    return false;
  }

  static bool _entryMatchesSlotKey(
    AuditHistoryEntry entry,
    String slotBaseKey,
  ) {
    final parts = slotBaseKey.split('\x1f');
    if (parts.length < 6) return false;
    return entry.categoryId == parts[0] &&
        entry.subcategoryTitle == parts[1] &&
        entry.hour == int.tryParse(parts[2]) &&
        entry.minute == int.tryParse(parts[3]) &&
        entry.rewardMH == int.tryParse(parts[4]) &&
        entry.dayIndex == int.tryParse(parts[5]);
  }

  static int _dayIndexFromDate(DateTime date) {
    final weekday = date.weekday;
    if (weekday == DateTime.sunday) return 6;
    return weekday - 1;
  }

  static DateTime? _localDateFromIso(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static final RegExp _isoDayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static bool _pendingKeyMatchesSlot(String pendingKey, String slotBaseKey) {
    return pendingKey == slotBaseKey ||
        _baseScheduleSlotKeyFromPendingKey(pendingKey) == slotBaseKey;
  }

  static String _baseScheduleSlotKeyFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return pendingKey;
    if (_isoDayPattern.hasMatch(parts.last) ||
        int.tryParse(parts.last) != null) {
      return parts.sublist(0, parts.length - 1).join('\x1f');
    }
    return pendingKey;
  }

  static String? _submittedAtIsoFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return null;
    final suffix = parts.last;
    if (_isoDayPattern.hasMatch(suffix)) return suffix;
    final micros = int.tryParse(suffix);
    if (micros == null) return null;
    return DateTime.fromMicrosecondsSinceEpoch(micros).toIso8601String();
  }
}
