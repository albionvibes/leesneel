import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Глобальная очередь тапов по push — живёт вне дерева виджетов.
class NotificationTapController extends ChangeNotifier {
  NotificationTapController._();

  static final NotificationTapController instance =
      NotificationTapController._();

  ({int id, String? payload})? _pending;
  VoidCallback? _applyPending;

  bool get hasPending => _pending != null;

  /// Регистрирует обработчик навигации (без BuildContext).
  void bindApplyHandler(VoidCallback? handler) {
    _applyPending = handler;
    if (handler != null && _pending != null) {
      _scheduleApply();
    }
  }

  void recordResponse(NotificationResponse response) {
    _pending = (id: response.id ?? 0, payload: response.payload);
    debugPrint(
      'NotificationTapController: tap id=${response.id} '
      'payload=${response.payload}',
    );
    notifyListeners();
    _scheduleApply();
  }

  void _scheduleApply() {
    final handler = _applyPending;
    if (handler == null) {
      debugPrint('NotificationTapController: tap queued, handler not bound');
      return;
    }
    SchedulerBinding.instance.scheduleFrameCallback((_) => handler());
  }

  ({int id, String? payload})? peekPending() => _pending;

  ({int id, String? payload})? takePending() {
    final tap = _pending;
    _pending = null;
    return tap;
  }
}
