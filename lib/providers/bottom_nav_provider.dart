import 'package:flutter/foundation.dart';

/// Провайдер индекса нижней навигации (по [FlutterExperts](https://flutterexperts.com/bottom-navigation-bar-using-provider-flutter/)).
/// При смене вкладки уведомляет слушателей без setState в экране.
class BottomNavProvider with ChangeNotifier {
  int _currentIndex = 3; // Рынок — активная вкладка по умолчанию

  int get currentIndex => _currentIndex;

  set currentIndex(int value) {
    if (_currentIndex == value) return;
    _currentIndex = value;
    notifyListeners();
  }
}
