import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push другому участнику: предложена смена цели KPI.
class KpiGoalChangeProposalScheduler {
  KpiGoalChangeProposalScheduler._();

  static const int notificationId =
      KpiGoalChangeProposalNotificationIds.notificationId;

  static Future<void> showNow({
    required String companionId,
    required String proposerName,
    required double oldTarget,
    required double newTarget,
    required String unit,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.kpiGoalChangeProposalBody(
        companionId: companionId,
        proposerName: proposerName,
        oldTarget: oldTarget,
        newTarget: newTarget,
        unit: unit,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }
}
