import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Антикризисный push чемпиону: 2+ дня без подтверждённых вкладов (сценарий 8).
class StreakRiskScheduler {
  StreakRiskScheduler._();

  static const int notificationId = StreakRiskNotificationIds.notificationId;
  static const int testNotificationId =
      StreakRiskNotificationIds.testNotificationId;

  /// Сколько полных дней простоя считаем «риском потери стрика».
  static const int idleDaysThreshold = 2;

  /// Час локального времени для запланированного пуша.
  static const int _pushHour = 10;

  /// Dev: антикризисный push через несколько секунд.
  static Future<void> scheduleTestStreakRisk({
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
      body: CompanionNotificationCopy.streakRiskBody(companionId: companionId),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.safe,
    );
  }

  /// Перепланировать одноразовый push на (день последнего вклада + 2 дня) в 10:00.
  static Future<void> sync({
    required String? lastApprovedContributionDateIso,
    required String companionId,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled) return;

    final lastApproved = _parseIsoDate(lastApprovedContributionDateIso);
    if (lastApproved == null) return;

    final notifyAt = _notifyAtForAnchor(lastApproved);
    final now = tz.TZDateTime.now(tz.local);
    if (!notifyAt.isAfter(now)) return;

    await service.requestPermissions();

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
        body: CompanionNotificationCopy.streakRiskBody(companionId: companionId),
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: NotificationDeepLink.safe,
      );
    } catch (e, st) {
      debugPrint('StreakRiskScheduler: sync failed: $e\n$st');
    }
  }

  /// Немедленный push (catch-up при открытии приложения).
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.streakRiskBody(companionId: companionId),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.safe,
    );
  }

  static tz.TZDateTime _notifyAtForAnchor(DateTime lastApprovedDate) {
    final local = tz.local;
    return tz.TZDateTime(
      local,
      lastApprovedDate.year,
      lastApprovedDate.month,
      lastApprovedDate.day,
      _pushHour,
    ).add(const Duration(days: idleDaysThreshold));
  }

  static DateTime? _parseIsoDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }
}
