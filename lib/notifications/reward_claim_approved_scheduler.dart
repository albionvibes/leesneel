import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push чемпиону: регулятор подтвердил получение награды (сценарий 15).
class RewardClaimApprovedScheduler {
  RewardClaimApprovedScheduler._();

  static const int notificationId =
      RewardClaimApprovedNotificationIds.notificationId;
  static const int testNotificationId =
      RewardClaimApprovedNotificationIds.testNotificationId;

  /// Немедленный push: заявка на получение награды одобрена.
  static Future<void> showNow({
    required String companionId,
    required int spentCoins,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.rewardClaimApprovedBody(
        companionId: companionId,
        spentCoins: spentCoins,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.market,
    );
  }

  /// Dev: пуш «награда получена» через несколько секунд.
  static Future<void> scheduleTestApproved({
    required String companionId,
    int spentCoins = 100,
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
      body: CompanionNotificationCopy.rewardClaimApprovedBody(
        companionId: companionId,
        spentCoins: spentCoins,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.market,
    );
  }
}
