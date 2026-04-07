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
    final validKeys = _validScheduleSlotKeys(events);
    final pruned = _data.scheduleSlotPhotoUploadedKeys
        .where(validKeys.contains)
        .toList();
    _data = _data.copyWith(
      scheduleEvents: events,
      scheduleConfigured: events.isNotEmpty,
      scheduleSlotPhotoUploadedKeys: pruned,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  static Set<String> _validScheduleSlotKeys(List<SafeScheduleEvent> events) {
    final out = <String>{};
    for (final e in events) {
      for (final d in e.dayIndices) {
        if (d >= 0 && d <= 6) out.add(e.scheduleSlotKey(d));
      }
    }
    return out;
  }

  /// Атлет отправил фото по слоту — регулятор видит «Фото загружено» в графике.
  Future<void> markScheduleSlotPhotoUploaded(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    if (dayIndex < 0 || dayIndex > 6) return;
    final exists = _data.scheduleEvents.any(
      (e) => _sameScheduleEvent(e, event) && e.dayIndices.contains(dayIndex),
    );
    if (!exists) return;
    final key = event.scheduleSlotKey(dayIndex);
    if (_data.scheduleSlotPhotoUploadedKeys.contains(key)) return;
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: [
        ..._data.scheduleSlotPhotoUploadedKeys,
        key,
      ],
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Убрать один день из записи графика (родитель). Если дней не осталось — удалить запись.
  Future<void> removeScheduleDayFromEvent(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    if (dayIndex < 0 || dayIndex > 6) return;
    final events = [..._data.scheduleEvents];
    final idx = events.indexWhere((e) => _sameScheduleEvent(e, event));
    if (idx < 0) return;
    final e = events[idx];
    if (!e.dayIndices.contains(dayIndex)) return;
    final newDays = [...e.dayIndices]..remove(dayIndex);
    if (newDays.isEmpty) {
      events.removeAt(idx);
    } else {
      events[idx] = SafeScheduleEvent(
        dayIndices: newDays,
        categoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
        hour: e.hour,
        minute: e.minute,
        rewardMH: e.rewardMH,
      );
    }
    await setScheduleEvents(events);
  }

  static bool _sameScheduleEvent(SafeScheduleEvent a, SafeScheduleEvent b) {
    if (a.categoryId != b.categoryId ||
        a.subcategoryTitle != b.subcategoryTitle ||
        a.hour != b.hour ||
        a.minute != b.minute ||
        a.rewardMH != b.rewardMH) {
      return false;
    }
    if (a.dayIndices.length != b.dayIndices.length) return false;
    final sa = Set<int>.from(a.dayIndices);
    return sa.length == b.dayIndices.length &&
        b.dayIndices.every((d) => sa.contains(d));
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
