import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_ids.dart';

/// Push чемпиону о доработке: вклад отклонён, мягкая коррекция (сценарий 7).
class ContributionRejectedScheduler {
  ContributionRejectedScheduler._();

  static const int notificationId =
      ContributionRejectedNotificationIds.notificationId;
  static const int testNotificationId =
      ContributionRejectedNotificationIds.testNotificationId;

  /// Немедленный push: вклад переведён в статус «отклонён».
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.contributionRejectedBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
    );
  }

  /// Dev: пуш «вклад отклонён» через несколько секунд.
  static Future<void> scheduleTestRejected({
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
      body: CompanionNotificationCopy.contributionRejectedBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
