import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push атлету: 3 пропуска KPI подряд — Margin Call.
class KpiMarginCallScheduler {
  KpiMarginCallScheduler._();

  static const int notificationId =
      KpiMarginCallNotificationIds.notificationId;

  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiMarginCallBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
