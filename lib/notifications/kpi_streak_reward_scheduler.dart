import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push атлету: стрик KPI завершён, NC начислены.
class KpiStreakRewardScheduler {
  KpiStreakRewardScheduler._();

  static const int notificationId =
      KpiStreakRewardNotificationIds.notificationId;

  static Future<void> showNow({
    required String companionId,
    required int streakLength,
    required int rewardNc,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiStreakRewardBody(
        companionId: companionId,
        streakLength: streakLength,
        rewardNc: rewardNc,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
