import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push регулятору о новом вкладе в очереди аудита («нужно решение», сценарий 5).
class NewAuditReminderScheduler {
  NewAuditReminderScheduler._();

  static const int notificationId = NewAuditNotificationIds.notificationId;
  static const int testNotificationId =
      NewAuditNotificationIds.testNotificationId;

  /// Немедленный push: новый вклад появился в аудите регулятора.
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.newAuditBody(companionId: companionId),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.audit,
    );
  }

  /// Dev: пуш «новый вклад на проверке» через несколько секунд.
  static Future<void> scheduleTestNewAudit({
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
      body: CompanionNotificationCopy.newAuditBody(companionId: companionId),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.audit,
    );
  }
}
