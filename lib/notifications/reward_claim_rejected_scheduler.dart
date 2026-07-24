import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push чемпиону: регулятор отклонил заявку на получение награды (сценарий 16).
class RewardClaimRejectedScheduler {
  RewardClaimRejectedScheduler._();

  static const int notificationId =
      RewardClaimRejectedNotificationIds.notificationId;
  static const int testNotificationId =
      RewardClaimRejectedNotificationIds.testNotificationId;

  /// Немедленный push: заявка на получение награды отклонена.
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.rewardClaimRejectedBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.market,
    );
  }

  /// Dev: пуш «заявка на получение награды отклонена» через несколько секунд.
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
      body: CompanionNotificationCopy.rewardClaimRejectedBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.market,
    );
  }
}
