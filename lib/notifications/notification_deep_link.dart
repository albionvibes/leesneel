import 'dart:convert';

import '../models/safe_dashboard_data.dart';
import 'notification_ids.dart';

/// Цель навигации при тапе на push-уведомление.
class NotificationNavigationTarget {
  const NotificationNavigationTarget({
    required this.tabIndex,
    this.calendarSlotKey,
    this.safeHighlightPro = false,
  });

  /// 0 Сейф, 1 Календарь/График, 2 Аудит, 3 Рынок.
  final int tabIndex;
  final String? calendarSlotKey;
  final bool safeHighlightPro;
}

/// Payload и fallback-разбор для deep link из push.
abstract final class NotificationDeepLink {
  NotificationDeepLink._();

  static const String _prefix = 'ln:';

  static const String safe = '${_prefix}safe';
  static const String safePro = '${_prefix}safe:pro';
  static const String calendar = '${_prefix}calendar';
  static const String audit = '${_prefix}audit';
  static const String market = '${_prefix}market';

  static String calendarSlot(String slotKey) {
    final encoded = base64Url.encode(utf8.encode(slotKey));
    return '${_prefix}calendar:$encoded';
  }

  static String silenceForRole({required bool isRegulator}) =>
      isRegulator ? calendar : safe;

  static NotificationNavigationTarget? resolve({
    required int notificationId,
    String? payload,
    required bool isRegulator,
  }) {
    final fromPayload = _parsePayload(payload);
    if (fromPayload != null) return fromPayload;
    return _fromNotificationId(notificationId, isRegulator: isRegulator);
  }

  static NotificationNavigationTarget? _parsePayload(String? payload) {
    if (payload == null || payload.isEmpty || !payload.startsWith(_prefix)) {
      return null;
    }

    if (payload == safe) {
      return const NotificationNavigationTarget(tabIndex: 0);
    }
    if (payload == safePro) {
      return const NotificationNavigationTarget(
        tabIndex: 0,
        safeHighlightPro: true,
      );
    }
    if (payload == calendar) {
      return const NotificationNavigationTarget(tabIndex: 1);
    }
    if (payload == audit) {
      return const NotificationNavigationTarget(tabIndex: 2);
    }
    if (payload == market) {
      return const NotificationNavigationTarget(tabIndex: 3);
    }

    const calendarPrefix = '${_prefix}calendar:';
    if (payload.startsWith(calendarPrefix)) {
      final encoded = payload.substring(calendarPrefix.length);
      if (encoded.isEmpty) {
        return const NotificationNavigationTarget(tabIndex: 1);
      }
      try {
        final slotKey = utf8.decode(base64Url.decode(encoded));
        return NotificationNavigationTarget(
          tabIndex: 1,
          calendarSlotKey: slotKey,
        );
      } catch (_) {
        return const NotificationNavigationTarget(tabIndex: 1);
      }
    }

    return null;
  }

  static NotificationNavigationTarget? _fromNotificationId(
    int id, {
    required bool isRegulator,
  }) {
    if (_isScheduleReminderId(id) || id == 9999 || id == 9998) {
      return const NotificationNavigationTarget(tabIndex: 1);
    }
    if (id == DailySummaryNotificationIds.notificationId ||
        id == DailySummaryNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(tabIndex: 0);
    }
    if (id == SilenceReactivationNotificationIds.notificationId ||
        id == SilenceReactivationNotificationIds.testNotificationId) {
      return NotificationNavigationTarget(tabIndex: isRegulator ? 1 : 0);
    }
    if (id == NewAuditNotificationIds.notificationId ||
        id == NewAuditNotificationIds.testNotificationId ||
        id == AuditOverdueNotificationIds.notificationId ||
        id == AuditOverdueNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(tabIndex: 2);
    }
    if (id == ContributionApprovedNotificationIds.notificationId ||
        id == ContributionApprovedNotificationIds.testNotificationId ||
        id == StreakRiskNotificationIds.notificationId ||
        id == StreakRiskNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(tabIndex: 0);
    }
    if (id == ContractRequestNotificationIds.notificationId ||
        id == ContractRequestNotificationIds.testNotificationId ||
        id == ContractActivatedNotificationIds.notificationId ||
        id == ContractActivatedNotificationIds.testNotificationId ||
        id == MarketGoalReminderNotificationIds.notificationId ||
        id == MarketGoalReminderNotificationIds.testNotificationId ||
        id == RewardClaimApprovedNotificationIds.notificationId ||
        id == RewardClaimApprovedNotificationIds.testNotificationId ||
        id == RewardClaimRejectedNotificationIds.notificationId ||
        id == RewardClaimRejectedNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(tabIndex: 3);
    }
    if (id == RewardClaimRequestNotificationIds.notificationId ||
        id == RewardClaimRequestNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(tabIndex: 2);
    }
    if (id == ProThresholdNotificationIds.notificationId ||
        id == ProThresholdNotificationIds.testNotificationId) {
      return const NotificationNavigationTarget(
        tabIndex: 0,
        safeHighlightPro: true,
      );
    }
    return null;
  }

  static bool _isScheduleReminderId(int id) {
    return (id >= ScheduleReminderNotificationIds.earlyRangeStart &&
            id < ScheduleReminderNotificationIds.earlyRangeEnd) ||
        (id >= ScheduleReminderNotificationIds.lastCallRangeStart &&
            id < ScheduleReminderNotificationIds.lastCallRangeEnd);
  }

  static int? dayIndexFromSlotKey(String slotKey) {
    final parts = slotKey.split('\x1f');
    if (parts.length < 6) return null;
    return int.tryParse(parts[5]);
  }

  static ({String slotKey, int dayIndex})? findCurrentScheduleSlot(
    List<SafeScheduleEvent> events,
  ) {
    if (events.isEmpty) return null;

    final now = DateTime.now();
    final todayIndex = now.weekday - 1;
    final nowMinutes = now.hour * 60 + now.minute;

    final todaySlots = <({SafeScheduleEvent event, int dayIndex, int minutes})>[];
    for (final event in events) {
      if (!event.dayIndices.contains(todayIndex)) continue;
      todaySlots.add((
        event: event,
        dayIndex: todayIndex,
        minutes: event.hour * 60 + event.minute,
      ));
    }
    todaySlots.sort((a, b) => a.minutes.compareTo(b.minutes));

    for (final slot in todaySlots) {
      if (slot.minutes + 120 >= nowMinutes) {
        return (
          slotKey: slot.event.scheduleSlotKey(slot.dayIndex),
          dayIndex: slot.dayIndex,
        );
      }
    }

    if (todaySlots.isNotEmpty) {
      final last = todaySlots.last;
      return (
        slotKey: last.event.scheduleSlotKey(last.dayIndex),
        dayIndex: last.dayIndex,
      );
    }

    for (var offset = 1; offset <= 7; offset++) {
      final dayIndex = (todayIndex + offset) % 7;
      for (final event in events) {
        if (event.dayIndices.contains(dayIndex)) {
          return (
            slotKey: event.scheduleSlotKey(dayIndex),
            dayIndex: dayIndex,
          );
        }
      }
    }
    return null;
  }
}
