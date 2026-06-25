import 'package:flutter/foundation.dart';

import '../models/safe_dashboard_data.dart';
import '../notifications/notification_deep_link.dart';

/// Фокус UI после deep link (календарь, PRO на сейфе).
class NotificationNavigationProvider with ChangeNotifier {
  String? _calendarHighlightSlotKey;
  int? _calendarDayIndex;
  bool _safeHighlightPro = false;

  String? get calendarHighlightSlotKey => _calendarHighlightSlotKey;
  int? get calendarDayIndex => _calendarDayIndex;
  bool get safeHighlightPro => _safeHighlightPro;

  void applyTarget(
    NotificationNavigationTarget target, {
    required List<SafeScheduleEvent> scheduleEvents,
  }) {
    _safeHighlightPro = target.safeHighlightPro;

    if (target.tabIndex == 1) {
      _applyCalendarFocus(
        slotKey: target.calendarSlotKey,
        scheduleEvents: scheduleEvents,
      );
    } else {
      _calendarHighlightSlotKey = null;
      _calendarDayIndex = null;
    }

    notifyListeners();
  }

  void _applyCalendarFocus({
    required String? slotKey,
    required List<SafeScheduleEvent> scheduleEvents,
  }) {
    if (slotKey != null) {
      _calendarHighlightSlotKey = slotKey;
      _calendarDayIndex =
          NotificationDeepLink.dayIndexFromSlotKey(slotKey) ??
          DateTime.now().weekday - 1;
      return;
    }

    final current = NotificationDeepLink.findCurrentScheduleSlot(scheduleEvents);
    if (current != null) {
      _calendarHighlightSlotKey = current.slotKey;
      _calendarDayIndex = current.dayIndex;
    } else {
      _calendarHighlightSlotKey = null;
      _calendarDayIndex = DateTime.now().weekday - 1;
    }
  }
}
