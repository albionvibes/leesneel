import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_ids.dart';

/// Планирует локальные напоминания «за 3 часа до слота» для атлета.
class ScheduleReminderScheduler {
  ScheduleReminderScheduler._();

  static const int idRangeStart = ScheduleReminderNotificationIds.rangeStart;
  static const int idRangeEnd = ScheduleReminderNotificationIds.rangeEnd;

  /// Id для разового dev-теста (не пересекается с еженедельными слотами).
  static const int testNotificationId = 9999;

  static final Set<int> _lastScheduledIds = {};

  /// Разовое уведомление с тем же текстом, что и прод (без ожидания 3 ч).
  static Future<void> scheduleTestReminder({
    required String companionId,
    String categoryTitle = 'Спорт',
    Duration delay = const Duration(seconds: 5),
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    final notifyAt = tz.TZDateTime.now(tz.local).add(delay);
    final title = CompanionNotificationCopy.scheduleReminderTitle(companionId);
    final body = CompanionNotificationCopy.scheduleReminderBody(
      companionId: companionId,
      categoryTitle: categoryTitle,
    );

    await service.plugin.cancel(id: testNotificationId);
    await service.plugin.zonedSchedule(
      id: testNotificationId,
      title: title,
      body: body,
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Перепланировать все напоминания по текущему графику.
  static Future<void> sync({
    required List<SafeScheduleEvent> events,
    required List<DepositCategory> categories,
    required String companionId,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) {
      await service.initialize();
    }

    await _cancelPreviouslyScheduled(service);

    if (!enabled || events.isEmpty) return;

    await service.requestPermissions();

    final cats = categories.isNotEmpty ? categories : defaultDepositCategories;
    final plugin = service.plugin;
    final details = service.scheduleReminderDetails();
    final title = CompanionNotificationCopy.scheduleReminderTitle(companionId);

    final scheduledIds = <int>{};

    for (final event in events) {
      for (final dayIndex in event.dayIndices) {
        if (dayIndex < 0 || dayIndex > 6) continue;

        final notifyAt = _nextNotifyDateTime(
          dayIndex: dayIndex,
          hour: event.hour,
          minute: event.minute,
        );
        if (notifyAt == null) continue;

        final categoryTitle = _categoryTitleForEvent(event, cats);
        final body = CompanionNotificationCopy.scheduleReminderBody(
          companionId: companionId,
          categoryTitle: categoryTitle,
        );
        final id = _notificationId(event, dayIndex);
        if (scheduledIds.contains(id)) continue;
        scheduledIds.add(id);

        try {
          await plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: notifyAt,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        } catch (e, st) {
          debugPrint(
            'ScheduleReminderScheduler: failed id=$id: $e\n$st',
          );
        }
      }
    }

    _lastScheduledIds
      ..clear()
      ..addAll(scheduledIds);
  }

  static Future<void> _cancelPreviouslyScheduled(
    LocalNotificationsService service,
  ) async {
    if (_lastScheduledIds.isNotEmpty) {
      await service.cancelIds(_lastScheduledIds);
      _lastScheduledIds.clear();
      return;
    }
    await service.cancelScheduleReminderRange();
  }

  static int _notificationId(SafeScheduleEvent event, int dayIndex) {
    final key = event.scheduleSlotKey(dayIndex);
    final offset = key.hashCode.abs() % (idRangeEnd - idRangeStart);
    return idRangeStart + offset;
  }

  static String _categoryTitleForEvent(
    SafeScheduleEvent event,
    List<DepositCategory> categories,
  ) {
    final categoryId = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: event.categoryId,
      subcategoryTitle: event.subcategoryTitle,
    );
    for (final c in categories) {
      if (c.id == categoryId) return c.title;
    }
    return event.subcategoryTitle.trim().isNotEmpty
        ? event.subcategoryTitle
        : 'вклад';
  }

  /// Следующий момент «за 3 часа до слота» в локальной TZ.
  static tz.TZDateTime? _nextNotifyDateTime({
    required int dayIndex,
    required int hour,
    required int minute,
  }) {
    final local = tz.local;
    final now = tz.TZDateTime.now(local);
    final slotWeekday = _dartWeekdayFromDayIndex(dayIndex);

    var slot = tz.TZDateTime(
      local,
      now.year,
      now.month,
      now.day,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );

    while (slot.weekday != slotWeekday) {
      slot = slot.add(const Duration(days: 1));
    }

    var notifyAt = slot.subtract(const Duration(hours: 3));
    while (!notifyAt.isAfter(now)) {
      slot = slot.add(const Duration(days: 7));
      notifyAt = slot.subtract(const Duration(hours: 3));
    }

    return notifyAt;
  }

  /// Индекс дня в графике: 0=Пн … 6=Вс → [DateTime.weekday].
  static int _dartWeekdayFromDayIndex(int dayIndex) {
    if (dayIndex == 6) return DateTime.sunday;
    return dayIndex + 1;
  }
}
