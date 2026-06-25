import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Reminder регулятору: вклады висят в аудите дольше 12 ч без решения (сценарий 9).
class AuditOverdueScheduler {
  AuditOverdueScheduler._();

  static const int notificationId = AuditOverdueNotificationIds.notificationId;
  static const int testNotificationId =
      AuditOverdueNotificationIds.testNotificationId;

  /// Сколько вклад может «висеть» в аудите без решения до напоминания.
  static const Duration overdueAfter = Duration(hours: 12);

  /// Dev: reminder через несколько секунд.
  static Future<void> scheduleTestAuditOverdue({
    required String companionId,
    Duration delay = const Duration(seconds: 5),
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    final notifyAt = tz.TZDateTime.now(tz.local).add(delay);
    await service.plugin.cancel(id: testNotificationId);
    await service.plugin.zonedSchedule(
      id: testNotificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.auditOverdueBody(companionId: companionId),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.audit,
    );
  }

  /// Перепланировать reminder на (время отправки самого старого вклада + 12 ч).
  static Future<void> sync({
    required DateTime? earliestPendingSubmittedAt,
    required String companionId,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled || earliestPendingSubmittedAt == null) return;

    final notifyAt = tz.TZDateTime.from(
      earliestPendingSubmittedAt.add(overdueAfter),
      tz.local,
    );
    final now = tz.TZDateTime.now(tz.local);
    if (!notifyAt.isAfter(now)) return;

    await service.requestPermissions();

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
        body: CompanionNotificationCopy.auditOverdueBody(
          companionId: companionId,
        ),
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: NotificationDeepLink.audit,
      );
    } catch (e, st) {
      debugPrint('AuditOverdueScheduler: sync failed: $e\n$st');
    }
  }

  /// Немедленный reminder (catch-up при открытии приложения).
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.auditOverdueBody(companionId: companionId),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.audit,
    );
  }
}
