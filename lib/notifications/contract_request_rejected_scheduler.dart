import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_ids.dart';

/// Push чемпиону: регулятор отклонил запрос на контракт.
class ContractRequestRejectedScheduler {
  ContractRequestRejectedScheduler._();

  static const int notificationId =
      ContractRequestRejectedNotificationIds.notificationId;
  static const int testNotificationId =
      ContractRequestRejectedNotificationIds.testNotificationId;

  /// Немедленный push: запрос контракта отклонён регулятором.
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.contractRequestRejectedBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
    );
  }

  /// Dev: пуш «запрос контракта отклонён» через несколько секунд.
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
      body: CompanionNotificationCopy.contractRequestRejectedBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
