import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push атлету: родитель активировал KPI-Дневник.
class KpiActivatedScheduler {
  KpiActivatedScheduler._();

  static const int notificationId = KpiActivatedNotificationIds.notificationId;

  static Future<void> showNow({
    required String companionId,
    required String parentName,
    required String skillName,
    required double targetValue,
    required String unit,
    required int streakLength,
    required int rewardNc,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiActivatedBody(
        companionId: companionId,
        parentName: parentName,
        skillName: skillName,
        targetValue: targetValue,
        unit: unit,
        streakLength: streakLength,
        rewardNc: rewardNc,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
