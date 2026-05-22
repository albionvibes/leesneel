import 'package:flutter/foundation.dart';

import '../models/family_models.dart';
import '../models/user_profile.dart';
import '../repositories/family_repository.dart';

/// Состояние семьи текущего пользователя (привязка атлет ↔ регулятор).
class FamilyProvider with ChangeNotifier {
  FamilyProvider({FamilyRepository? repository})
      : _repository = repository ?? FamilyRepository();

  final FamilyRepository _repository;

  FamilyRecord? _family;
  bool _loading = false;

  FamilyRecord? get family => _family;
  bool get loading => _loading;

  Future<void> loadForFamilyId(String? familyId) async {
    if (familyId == null || familyId.isEmpty) {
      _family = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    _family = await _repository.getFamily(familyId);
    _loading = false;
    notifyListeners();
  }

  /// Новый код, пока вторая роль не подключена.
  Future<String?> refreshInviteCode({
    required String familyId,
    required String memberUserId,
    required AppRole profileRole,
  }) {
    final waitingFor = profileRole == AppRole.regulator
        ? InviteTargetRole.athlete
        : InviteTargetRole.regulator;
    return _repository.refreshInvite(
      familyId: familyId,
      memberUserId: memberUserId,
      waitingForRole: waitingFor,
    );
  }
}
