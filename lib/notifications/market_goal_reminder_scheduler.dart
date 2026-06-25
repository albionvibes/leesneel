import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Тихое напоминание: накопления есть, но давно нет действий на рынке (сценарий 13).
class MarketGoalReminderScheduler {
  MarketGoalReminderScheduler._();

  static const int notificationId =
      MarketGoalReminderNotificationIds.notificationId;
  static const int testNotificationId =
      MarketGoalReminderNotificationIds.testNotificationId;

  /// Период без действий на рынке/с целями до напоминания.
  static const Duration idleDuration = Duration(days: 3);

  /// Dev: тихое напоминание через несколько секунд.
  static Future<void> scheduleTestMarketGoalReminder({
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
      body: CompanionNotificationCopy.marketGoalReminderBody(
        companionId: companionId,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.market,
    );
  }

  /// Перепланировать одноразовый push на [lastMarketGoalActionAt] + [idleDuration].
  static Future<void> sync({
    required DateTime? lastMarketGoalActionAt,
    required String companionId,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled || lastMarketGoalActionAt == null) return;

    final notifyAt = _notifyAtForAction(lastMarketGoalActionAt);
    final now = tz.TZDateTime.now(tz.local);
    if (!notifyAt.isAfter(now)) return;

    await service.requestPermissions();

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
        body: CompanionNotificationCopy.marketGoalReminderBody(
          companionId: companionId,
        ),
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: NotificationDeepLink.market,
      );
    } catch (e, st) {
      debugPrint('MarketGoalReminderScheduler: sync failed: $e\n$st');
    }
  }

  /// Немедленное напоминание (catch-up при открытии приложения).
  static Future<void> showNow({required String companionId}) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.marketGoalReminderBody(
        companionId: companionId,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.market,
    );
  }

  static bool isIdlePeriodOver({
    required DateTime lastMarketGoalActionAt,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    return clock.difference(lastMarketGoalActionAt) >= idleDuration;
  }

  static tz.TZDateTime _notifyAtForAction(DateTime lastMarketGoalActionAt) {
    final local = tz.local;
    final action = tz.TZDateTime.from(lastMarketGoalActionAt, local);
    return action.add(idleDuration);
  }
}
