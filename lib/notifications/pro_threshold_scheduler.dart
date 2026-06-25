import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Milestone-push: достигнут порог PRO 80% или 90% (сценарий 12).
class ProThresholdScheduler {
  ProThresholdScheduler._();

  static const int notificationId = ProThresholdNotificationIds.notificationId;
  static const int testNotificationId =
      ProThresholdNotificationIds.testNotificationId;

  static const List<int> milestoneThresholds = [80, 90];

  /// Немедленный push о переходе через порог PRO.
  static Future<void> showNow({
    required String companionId,
    required int proPercent,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.proThresholdBody(
        companionId: companionId,
        proPercent: proPercent,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safePro,
    );
  }

  /// Dev: milestone-push через несколько секунд.
  static Future<void> scheduleTestProThreshold({
    required String companionId,
    int proPercent = 80,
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
      body: CompanionNotificationCopy.proThresholdBody(
        companionId: companionId,
        proPercent: proPercent,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.safePro,
    );
  }
}
