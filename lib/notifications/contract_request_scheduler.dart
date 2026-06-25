import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Push регулятору: чемпион запросил новый контракт/цель (сценарий 10).
class ContractRequestScheduler {
  ContractRequestScheduler._();

  static const int notificationId =
      ContractRequestNotificationIds.notificationId;
  static const int testNotificationId =
      ContractRequestNotificationIds.testNotificationId;

  /// Немедленный push: появился новый запрос контракта от чемпиона.
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.contractRequestBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.market,
    );
  }

  /// Dev: пуш «чемпион запросил контракт» через несколько секунд.
  static Future<void> scheduleTestContractRequest({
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
      body: CompanionNotificationCopy.contractRequestBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.market,
    );
  }
}
