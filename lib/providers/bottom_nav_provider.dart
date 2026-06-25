import 'package:flutter/foundation.dart';

/// Провайдер индекса нижней навигации (по [FlutterExperts](https://flutterexperts.com/bottom-navigation-bar-using-provider-flutter/)).
/// При смене вкладки уведомляет слушателей без setState в экране.
class BottomNavProvider with ChangeNotifier {
  BottomNavProvider({int? initialIndex})
      : _currentIndex = initialIndex ?? 3; // 3 = Рынок по умолчанию

  int _currentIndex;

  int get currentIndex => _currentIndex;

  set currentIndex(int value) {
    if (_currentIndex == value) return;
    _currentIndex = value;
    notifyListeners();
  }

  /// Переключить вкладку даже если индекс совпадает (для deep link).
  void setIndex(int value) {
    _currentIndex = value;
    notifyListeners();
  }
}
