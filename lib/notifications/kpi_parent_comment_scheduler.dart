import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push атлету: родитель оставил комментарий к записи KPI.
class KpiParentCommentScheduler {
  KpiParentCommentScheduler._();

  static const int notificationId =
      KpiParentCommentNotificationIds.notificationId;

  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiParentCommentBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
