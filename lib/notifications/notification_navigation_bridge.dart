import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../notifications/notification_deep_link.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/notification_navigation_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import 'notification_tap_controller.dart';

/// Применяет deep link напрямую через провайдеры, без BuildContext в callback.
abstract final class NotificationNavigationBridge {
  NotificationNavigationBridge._();

  static BottomNavProvider? _bottomNav;
  static NotificationNavigationProvider? _notificationNav;
  static SafeProvider? _safe;
  static UserProvider? _user;

  static void bind({
    required BottomNavProvider bottomNav,
    required NotificationNavigationProvider notificationNav,
    required SafeProvider safe,
    required UserProvider user,
  }) {
    _bottomNav = bottomNav;
    _notificationNav = notificationNav;
    _safe = safe;
    _user = user;
    NotificationTapController.instance.bindApplyHandler(applyPending);
    applyPending();
  }

  static void unbind() {
    _bottomNav = null;
    _notificationNav = null;
    _safe = null;
    _user = null;
    NotificationTapController.instance.bindApplyHandler(null);
  }

  static void applyPending() {
    final tap = NotificationTapController.instance.peekPending();
    if (tap == null) return;

    final bottomNav = _bottomNav;
    final notificationNav = _notificationNav;
    if (bottomNav == null || notificationNav == null) {
      debugPrint(
        'NotificationNavigationBridge: providers not bound yet, '
        'id=${tap.id}',
      );
      SchedulerBinding.instance.addPostFrameCallback((_) => applyPending());
      return;
    }

    final profile = _user?.profile;
    final target = NotificationDeepLink.resolve(
      notificationId: tap.id,
      payload: tap.payload,
      isRegulator: profile?.isRegulator ?? false,
    );
    if (target == null) {
      debugPrint(
        'NotificationNavigationBridge: no route for id=${tap.id} '
        'payload=${tap.payload}',
      );
      return;
    }

    NotificationTapController.instance.takePending();

    debugPrint(
      'NotificationNavigationBridge: navigate tab=${target.tabIndex}',
    );

    notificationNav.applyTarget(
      target,
      scheduleEvents: _safe?.data.scheduleEvents ?? const [],
    );
    bottomNav.setIndex(target.tabIndex);
  }
}
