import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push обоим участникам: смена цели KPI принята.
class KpiGoalAcceptedScheduler {
  KpiGoalAcceptedScheduler._();

  static const int notificationId =
      KpiGoalAcceptedNotificationIds.notificationId;

  static Future<void> showNow({
    required String companionId,
    required double newTarget,
    required String unit,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiGoalAcceptedBody(
        companionId: companionId,
        newTarget: newTarget,
        unit: unit,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
