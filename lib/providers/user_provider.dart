import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../repositories/user_repository.dart';

/// Текущий пользователь приложения. Загружается при старте; после онбординга сохраняется профиль.
class UserProvider with ChangeNotifier {
  UserProvider({UserRepository? repository})
      : _repository = repository ?? UserRepository();

  final UserRepository _repository;

  UserProfile? _profile;
  bool _loading = true;

  UserProfile? get profile => _profile;
  bool get isOnboarded => _profile != null;
  bool get loading => _loading;

  Future<void> load() async {
    _profile = await _repository.loadProfile();
    _loading = false;
    notifyListeners();
  }

  Future<void> completeOnboarding(UserProfile profile) async {
    await _repository.saveProfile(profile);
    _profile = profile;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _repository.clearProfile();
    _profile = null;
    notifyListeners();
  }
}
