import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import 'companion_notification_copy.dart';
import 'local_notifications_service.dart';
import 'notification_deep_link.dart';
import 'notification_ids.dart';

/// Локальные напоминания чемпиону по графику вкладов (3 ч и 10 мин до слота).
class ScheduleReminderScheduler {
  ScheduleReminderScheduler._();

  static const int idRangeStart = ScheduleReminderNotificationIds.earlyRangeStart;
  static const int idRangeEnd = ScheduleReminderNotificationIds.lastCallRangeEnd;

  static const int _earlyIdSpan =
      ScheduleReminderNotificationIds.earlyRangeEnd -
      ScheduleReminderNotificationIds.earlyRangeStart;
  static const int _lastCallIdSpan =
      ScheduleReminderNotificationIds.lastCallRangeEnd -
      ScheduleReminderNotificationIds.lastCallRangeStart;

  static const int testNotificationId = 9999;
  static const int testLastCallNotificationId = 9998;

  static final Set<int> _lastScheduledIds = {};

  /// Dev: раннее напоминание (текст сценария 1).
  static Future<void> scheduleTestReminder({
    required String companionId,
    String categoryTitle = 'Спорт',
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
      body: CompanionNotificationCopy.scheduleReminderBody(
        companionId: companionId,
        categoryTitle: categoryTitle,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.calendar,
    );
  }

  /// Dev: last call (текст сценария 2).
  static Future<void> scheduleTestLastCall({
    required String companionId,
    String contributionTitle = 'Сон Чемпиона',
    Duration delay = const Duration(seconds: 5),
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();
    await service.requestPermissions();

    final notifyAt = tz.TZDateTime.now(tz.local).add(delay);
    await service.plugin.cancel(id: testLastCallNotificationId);
    await service.plugin.zonedSchedule(
      id: testLastCallNotificationId,
      title: CompanionNotificationCopy.scheduleReminderTitle(companionId),
      body: CompanionNotificationCopy.scheduleLastCallBody(
        companionId: companionId,
        contributionTitle: contributionTitle,
      ),
      scheduledDate: notifyAt,
      notificationDetails: service.scheduleReminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: NotificationDeepLink.calendar,
    );
  }

  static Future<void> sync({
    required List<SafeScheduleEvent> events,
    required List<DepositCategory> categories,
    required String companionId,
    required bool enabled,
  }) async {
    final service = LocalNotificationsService.instance;
    if (!service.isInitialized) await service.initialize();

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

        final categoryTitle = _categoryTitleForEvent(event, cats);
        final contributionTitle = _contributionTitleForEvent(event);

        await _scheduleWeekly(
          plugin: plugin,
          details: details,
          title: title,
          event: event,
          dayIndex: dayIndex,
          hour: event.hour,
          minute: event.minute,
          offset: const Duration(hours: 3),
          idForSlot: _earlyNotificationId,
          body: CompanionNotificationCopy.scheduleReminderBody(
            companionId: companionId,
            categoryTitle: categoryTitle,
          ),
          scheduledIds: scheduledIds,
          logLabel: 'early',
        );

        await _scheduleWeekly(
          plugin: plugin,
          details: details,
          title: title,
          event: event,
          dayIndex: dayIndex,
          hour: event.hour,
          minute: event.minute,
          offset: const Duration(minutes: 10),
          idForSlot: _lastCallNotificationId,
          body: CompanionNotificationCopy.scheduleLastCallBody(
            companionId: companionId,
            contributionTitle: contributionTitle,
          ),
          scheduledIds: scheduledIds,
          logLabel: 'lastCall',
        );
      }
    }

    _lastScheduledIds
      ..clear()
      ..addAll(scheduledIds);
  }

  static Future<void> _scheduleWeekly({
    required FlutterLocalNotificationsPlugin plugin,
    required NotificationDetails details,
    required String title,
    required SafeScheduleEvent event,
    required int dayIndex,
    required int hour,
    required int minute,
    required Duration offset,
    required int Function(SafeScheduleEvent event, int dayIndex) idForSlot,
    required String body,
    required Set<int> scheduledIds,
    required String logLabel,
  }) async {
    final notifyAt = _nextNotifyBeforeSlot(
      dayIndex: dayIndex,
      hour: hour,
      minute: minute,
      offset: offset,
    );
    if (notifyAt == null) return;

    final id = idForSlot(event, dayIndex);
    if (scheduledIds.contains(id)) return;
    scheduledIds.add(id);
    final payload = NotificationDeepLink.calendarSlot(
      event.scheduleSlotKey(dayIndex),
    );

    try {
      await plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: notifyAt,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      );
    } catch (e, st) {
      debugPrint('ScheduleReminderScheduler: $logLabel id=$id: $e\n$st');
    }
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

  static int _earlyNotificationId(SafeScheduleEvent event, int dayIndex) {
    final key = '${event.scheduleSlotKey(dayIndex)}\x1fearly';
    final offset = key.hashCode.abs() % _earlyIdSpan;
    return ScheduleReminderNotificationIds.earlyRangeStart + offset;
  }

  static int _lastCallNotificationId(SafeScheduleEvent event, int dayIndex) {
    final key = '${event.scheduleSlotKey(dayIndex)}\x1flast';
    final offset = key.hashCode.abs() % _lastCallIdSpan;
    return ScheduleReminderNotificationIds.lastCallRangeStart + offset;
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

  static String _contributionTitleForEvent(SafeScheduleEvent event) {
    final title = event.subcategoryTitle.trim();
    return title.isNotEmpty ? title : 'вклад';
  }

  /// Ближайший момент [offset] до начала слота (еженедельное повторение).
  static tz.TZDateTime? _nextNotifyBeforeSlot({
    required int dayIndex,
    required int hour,
    required int minute,
    required Duration offset,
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

    var notifyAt = slot.subtract(offset);
    while (!notifyAt.isAfter(now)) {
      slot = slot.add(const Duration(days: 7));
      notifyAt = slot.subtract(offset);
    }

    return notifyAt;
  }

  static int _dartWeekdayFromDayIndex(int dayIndex) {
    if (dayIndex == 6) return DateTime.sunday;
    return dayIndex + 1;
  }
}
