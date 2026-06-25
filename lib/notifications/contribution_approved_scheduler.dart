import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push чемпиону об успехе: вклад подтверждён, монеты начислены (сценарий 6).
class ContributionApprovedScheduler {
  ContributionApprovedScheduler._();

  static const int notificationId =
      ContributionApprovedNotificationIds.notificationId;
  static const int testNotificationId =
      ContributionApprovedNotificationIds.testNotificationId;

  /// Немедленный push: вклад переведён в статус «подтверждён».
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.contributionApprovedBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }

  /// Dev: пуш «вклад подтверждён» через несколько секунд.
  static Future<void> scheduleTestApproved({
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
      body: CompanionNotificationCopy.contributionApprovedBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.safe,
    );
  }
}
