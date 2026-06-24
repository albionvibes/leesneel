import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_ids.dart';

/// Ежедневное вечернее напоминание заполнить Детектор транзакций.
class DetectorReminderScheduler {
  DetectorReminderScheduler._();

  static const int notificationId =
      DetectorReminderNotificationIds.notificationId;
  static const int testNotificationId =
      DetectorReminderNotificationIds.testNotificationId;

  /// Dev: напоминание через несколько секунд.
  static Future<void> scheduleTestDetectorReminder({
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
      body: CompanionNotificationCopy.detectorReminderBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Перепланировать ежедневное напоминание на [hour]:[minute] местного времени.
  ///
  /// При [enabled] == false отменяем запланированное уведомление.
  static Future<void> sync({
    required String companionId,
    required int hour,
    required int minute,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled) return;

    await service.requestPermissions();

    final notifyAt = _nextNotifyAt(hour: hour, minute: minute);
    if (notifyAt == null) return;

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
        body: CompanionNotificationCopy.detectorReminderBody(
          companionId: companionId,
        ),
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e, st) {
      debugPrint('DetectorReminderScheduler: sync failed: $e\n$st');
    }
  }

  /// Немедленный push (catch-up при открытии приложения, если напоминание пропущено).
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.detectorReminderBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
    );
  }

  static tz.TZDateTime? _nextNotifyAt({
    required int hour,
    required int minute,
  }) {
    final local = tz.local;
    final now = tz.TZDateTime.now(local);
    var notifyAt = tz.TZDateTime(
      local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!notifyAt.isAfter(now)) {
      notifyAt = notifyAt.add(const Duration(days: 1));
    }
    return notifyAt;
  }
}
