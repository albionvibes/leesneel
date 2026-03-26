import 'package:flutter/foundation.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../repositories/safe_repository.dart';

/// Данные вкладки «Сейф». Загружаются при старте; обновляются при действиях пользователя.
class SafeProvider with ChangeNotifier {
  SafeProvider({SafeRepository? repository})
      : _repository = repository ?? SafeRepository();

  final SafeRepository _repository;

  SafeDashboardData _data = const SafeDashboardData();
  bool _loading = true;

  SafeDashboardData get data => _data;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _data = await _repository.load();
    _loading = false;
    notifyListeners();
  }

  Future<void> setContributionCostConfigured(bool value) async {
    _data = _data.copyWith(contributionCostConfigured: value);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Сохранить настройки стоимости вкладов (категории и подкатегории). Данные общие для родителя и ребёнка.
  Future<void> setDepositCategories(List<DepositCategory> categories) async {
    _data = _data.copyWith(
      depositCategories: categories,
      contributionCostConfigured: true,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  Future<void> setScheduleConfigured(bool value) async {
    _data = _data.copyWith(scheduleConfigured: value);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Сохранить события графика вкладов.
  Future<void> setScheduleEvents(List<SafeScheduleEvent> events) async {
    _data = _data.copyWith(
      scheduleEvents: events,
      scheduleConfigured: events.isNotEmpty,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  Future<void> updateDashboard(SafeDashboardData data) async {
    _data = data;
    await _repository.save(_data);
    notifyListeners();
  }

  /// Обновить баланс, серию и PRO (например после синка с бэкендом).
  Future<void> updateBalanceAndStreak({
    int? balanceNc,
    int? streakDays,
    double? proPercent,
  }) async {
    _data = _data.copyWith(
      balanceNc: balanceNc,
      streakDays: streakDays,
      proPercent: proPercent,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Обновить счётчики контрактов и вкладов на проверке.
  Future<void> updateCounts({
    int? contractsCount,
    int? pendingDepositsCount,
  }) async {
    _data = _data.copyWith(
      contractsCount: contractsCount,
      pendingDepositsCount: pendingDepositsCount,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Установить список смарт-контрактов (целей).
  Future<void> setSmartContracts(List<SmartContractGoal> list) async {
    _data = _data.copyWith(smartContracts: list);
    await _repository.save(_data);
    notifyListeners();
  }
}
