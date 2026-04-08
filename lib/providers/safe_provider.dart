import 'package:flutter/foundation.dart';
import 'dart:math' as math;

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
    final reconciled = _reconcileDailyState(_data);
    if (!_sameProgressState(_data, reconciled)) {
      _data = reconciled;
      await _repository.save(_data);
    } else {
      _data = reconciled;
    }
    _loading = false;
    notifyListeners();
  }

  /// Реально начислить вклад после аппрува регулятором.
  /// Возвращает начисленную сумму (с учетом бонуса PRO >= 90%).
  Future<int> approveContribution({
    required int baseRewardNc,
    bool decrementPending = true,
  }) async {
    final normalized = _reconcileDailyState(_data);
    final reward = effectiveRewardForContribution(
      baseRewardNc,
      data: normalized,
    );
    final now = DateTime.now();
    final today = _dateOnly(now);
    final lastApproved = _parseIsoDate(
      normalized.lastApprovedContributionDateIso,
    );
    final daysSince = lastApproved == null
        ? null
        : _daysBetween(lastApproved, today);
    final alreadyApprovedToday = daysSince == 0;
    final shouldContinueStreak = daysSince == null || daysSince <= 2;
    final nextStreak = alreadyApprovedToday
        ? normalized.streakDays
        : (shouldContinueStreak ? normalized.streakDays + 1 : 1);
    final nextPending = decrementPending
        ? math.max(0, normalized.pendingDepositsCount - 1)
        : normalized.pendingDepositsCount;
    _data = normalized.copyWith(
      balanceNc: normalized.balanceNc + reward,
      streakDays: nextStreak,
      proPercent: (normalized.proPercent + 0.02).clamp(0.0, 1.0),
      pendingDepositsCount: nextPending,
      lastApprovedContributionDateIso: _isoDate(today),
      lastTwoDayMissPenaltyAnchorDateIso: null,
    );
    await _repository.save(_data);
    notifyListeners();
    return reward;
  }

  /// Списать монеты при выкупе контракта на Рынке.
  /// Возвращает итоговую стоимость (с учетом скидки PRO >= 80%) или null, если не хватает баланса.
  Future<int?> spendOnMarket(int baseCostNc) async {
    final normalized = _reconcileDailyState(_data);
    final discounted = effectiveMarketCost(baseCostNc, data: normalized);
    if (normalized.balanceNc < discounted) return null;
    _data = normalized.copyWith(balanceNc: normalized.balanceNc - discounted);
    await _repository.save(_data);
    notifyListeners();
    return discounted;
  }

  int effectiveMarketCost(int baseCostNc, {SafeDashboardData? data}) {
    final source = data ?? _data;
    final discountMultiplier = source.proPercent >= 0.8 ? 0.75 : 1.0;
    return (baseCostNc * discountMultiplier).round();
  }

  int effectiveRewardForContribution(
    int baseRewardNc, {
    SafeDashboardData? data,
  }) {
    final source = data ?? _data;
    final bonusMultiplier = source.proPercent >= 0.9 ? 1.25 : 1.0;
    return (baseRewardNc * bonusMultiplier).round();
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

  /// Подтвердить вклад по конкретному слоту календаря:
  /// удалить его из очереди аудита и начислить награду.
  Future<int?> approveUploadedScheduleSlot(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    if (dayIndex < 0 || dayIndex > 6) return null;
    final key = event.scheduleSlotKey(dayIndex);
    if (!_data.scheduleSlotPhotoUploadedKeys.contains(key)) return null;
    final remaining = [..._data.scheduleSlotPhotoUploadedKeys]..remove(key);
    _data = _data.copyWith(scheduleSlotPhotoUploadedKeys: remaining);
    final rewarded = await approveContribution(
      baseRewardNc: event.rewardMH,
      decrementPending: true,
    );
    return rewarded;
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
    _data = _reconcileDailyState(data);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Обновить баланс, серию и PRO (например после синка с бэкендом).
  Future<void> updateBalanceAndStreak({
    int? balanceNc,
    int? streakDays,
    double? proPercent,
  }) async {
    _data = _reconcileDailyState(_data).copyWith(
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

  /// Полный сброс сейфа до дефолтных значений.
  Future<void> resetAllToDefaults() async {
    await _repository.clearAll();
    _data = const SafeDashboardData();
    notifyListeners();
  }

  static SafeDashboardData _reconcileDailyState(SafeDashboardData data) {
    final lastApproved = _parseIsoDate(data.lastApprovedContributionDateIso);
    if (lastApproved == null || data.streakDays <= 0) return data;
    final today = _dateOnly(DateTime.now());
    final daysSince = _daysBetween(lastApproved, today);
    if (daysSince < 3) return data;

    var nextPro = data.proPercent;
    var penaltyAnchor = data.lastTwoDayMissPenaltyAnchorDateIso;
    final currentAnchor = data.lastApprovedContributionDateIso;
    if (currentAnchor != null && penaltyAnchor != currentAnchor) {
      nextPro = (nextPro - 0.01).clamp(0.0, 1.0);
      penaltyAnchor = currentAnchor;
    }
    return data.copyWith(
      streakDays: 0,
      proPercent: nextPro,
      lastTwoDayMissPenaltyAnchorDateIso: penaltyAnchor,
    );
  }

  static bool _sameProgressState(SafeDashboardData a, SafeDashboardData b) {
    return a.streakDays == b.streakDays &&
        a.proPercent == b.proPercent &&
        a.lastTwoDayMissPenaltyAnchorDateIso ==
            b.lastTwoDayMissPenaltyAnchorDateIso;
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
  static int _daysBetween(DateTime from, DateTime to) {
    return to.difference(from).inDays;
  }

  static DateTime? _parseIsoDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
