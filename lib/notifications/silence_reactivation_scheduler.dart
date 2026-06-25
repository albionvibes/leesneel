import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Реактивационный push: 24 часа без целевого действия (сценарий 4).
class SilenceReactivationScheduler {
  SilenceReactivationScheduler._();

  static const int notificationId =
      SilenceReactivationNotificationIds.notificationId;
  static const int testNotificationId =
      SilenceReactivationNotificationIds.testNotificationId;

  static const Duration _silenceDuration = Duration(hours: 24);

  /// Dev: пуш «24 часа молчания» через несколько секунд.
  static Future<void> scheduleTestSilencePush({
    required String companionId,
    required bool isRegulator,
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
      body: CompanionNotificationCopy.silenceReactivationBody(
        companionId: companionId,
        isRegulator: isRegulator,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.silenceForRole(isRegulator: isRegulator),
    );
  }

  /// Перепланировать одноразовый push на [lastMeaningfulActionAt] + 24 ч.
  static Future<void> sync({
    required DateTime? lastMeaningfulActionAt,
    required String companionId,
    required bool isRegulator,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

    await service.plugin.cancel(id: notificationId);

    if (!enabled || lastMeaningfulActionAt == null) return;

    final notifyAt = _notifyAtForAction(lastMeaningfulActionAt);
    final now = tz.TZDateTime.now(tz.local);
    if (!notifyAt.isAfter(now)) return;

    await service.requestPermissions();

    final body = CompanionNotificationCopy.silenceReactivationBody(
      companionId: companionId,
      isRegulator: isRegulator,
    );
    final title = CompanionNotificationCopy.scheduleReminderTitle(companionId);

    try {
      await service.plugin.zonedSchedule(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: notifyAt,
        notificationDetails: service.scheduleReminderDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: NotificationDeepLink.silenceForRole(isRegulator: isRegulator),
      );
    } catch (e, st) {
      debugPrint('SilenceReactivationScheduler: sync failed: $e\n$st');
    }
  }

  /// Немедленный push (catch-up при открытии приложения).
  static Future<void> showNow({
    required String companionId,
    required bool isRegulator,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    await service.plugin.show(
      id: notificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.silenceReactivationBody(
        companionId: companionId,
        isRegulator: isRegulator,
      ),
      notificationDetails: service.scheduleReminderDetails(),
      payload: NotificationDeepLink.silenceForRole(isRegulator: isRegulator),
    );
  }

  static bool isSilencePeriodOver({
    required DateTime lastMeaningfulActionAt,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    return clock.difference(lastMeaningfulActionAt) >= _silenceDuration;
  }

  /// Можно отправить один push за текущий период бездействия.
  static bool shouldSendCatchUp({
    required DateTime lastMeaningfulActionAt,
    required DateTime? lastSilenceReactivationPushAt,
    DateTime? now,
  }) {
    if (!isSilencePeriodOver(
      lastMeaningfulActionAt: lastMeaningfulActionAt,
      now: now,
    )) {
      return false;
    }
    if (lastSilenceReactivationPushAt == null) return true;
    return lastSilenceReactivationPushAt.isBefore(lastMeaningfulActionAt);
  }

  static tz.TZDateTime _notifyAtForAction(DateTime lastMeaningfulActionAt) {
    final local = tz.local;
    final action = tz.TZDateTime.from(lastMeaningfulActionAt, local);
    return action.add(_silenceDuration);
  }
}
