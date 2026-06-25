import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/safe_dashboard_data.dart';
import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';
import 'yesterday_completion_stats.dart';

/// Ежедневный push в 09:00 local: отчёт компаньона за вчера (% плановых вкладов).
class DailySummaryScheduler {
  DailySummaryScheduler._();

  static const int notificationId = DailySummaryNotificationIds.notificationId;
  static const int testNotificationId =
      DailySummaryNotificationIds.testNotificationId;

  static const int _summaryHour = 9;
  static const int _summaryMinute = 0;

  /// Dev: отчёт за вчера через несколько секунд.
  static Future<void> scheduleTestSummary({
    required String companionId,
    required bool isRegulator,
    required SafeDashboardData data,
    Duration delay = const Duration(seconds: 5),
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final stats = YesterdayCompletionStats.compute(data, forDate: yesterday);
    final percent = stats?.completionPercent ?? 72;

    final notifyAt = tz.TZDateTime.now(tz.local).add(delay);
    await service.plugin.cancel(id: testNotificationId);
    await service.plugin.zonedSchedule(
      id: testNotificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.dailySummaryBody(
        companionId: companionId,
        completionPercent: percent,
        isRegulator: isRegulator,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.safe,
    );
  }

  /// Перепланировать ежедневный отчёт (09:00) с актуальным текстом.
  static Future<void> sync({
    required SafeDashboardData data,
    required String companionId,
    required bool isRegulator,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled || data.scheduleEvents.isEmpty) return;

    await service.requestPermissions();

    final notifyAt = _nextSummaryDateTime();
    if (notifyAt == null) return;

    final reportForDate = _dateOnly(
      notifyAt.subtract(const Duration(days: 1)),
    );
    final stats = YesterdayCompletionStats.compute(data, forDate: reportForDate);
    if (stats == null || stats.plannedCount == 0) return;

    final body = CompanionNotificationCopy.dailySummaryBody(
      companionId: companionId,
      completionPercent: stats.completionPercent,
      isRegulator: isRegulator,
    );
    final title = CompanionNotificationCopy.scheduleReminderTitle(companionId);

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: NotificationDeepLink.safe,
      );
    } catch (e, st) {
      debugPrint('DailySummaryScheduler: sync failed: $e\n$st');
    }
  }

  /// Показать отчёт немедленно (catch-up / dev).
  static Future<void> showNow({
    required String companionId,
    required bool isRegulator,
    required int completionPercent,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.dailySummaryBody(
        companionId: companionId,
        completionPercent: completionPercent,
        isRegulator: isRegulator,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }

  static bool isPastTodaySummaryTime() {
    final now = DateTime.now();
    final todayNine = DateTime(
      now.year,
      now.month,
      now.day,
      _summaryHour,
      _summaryMinute,
    );
    return !now.isBefore(todayNine);
  }

  static tz.TZDateTime? _nextSummaryDateTime() {
    final local = tz.local;
    final now = tz.TZDateTime.now(local);
    var notifyAt = tz.TZDateTime(
      local,
      now.year,
      now.month,
      now.day,
      _summaryHour,
      _summaryMinute,
    );
    if (!notifyAt.isAfter(now)) {
      notifyAt = notifyAt.add(const Duration(days: 1));
    }
    return notifyAt;
  }

  static DateTime _dateOnly(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);
}
