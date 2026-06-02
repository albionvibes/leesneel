import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' show join;
import 'package:path_provider/path_provider.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../notifications/companion_notification_copy.dart';
import '../notifications/daily_summary_scheduler.dart';
import '../notifications/yesterday_completion_stats.dart';
import '../repositories/safe_repository.dart';

/// Данные вкладки «Сейф». Загружаются при старте; обновляются при действиях пользователя.
class SafeProvider with ChangeNotifier {
  SafeProvider({
    SafeRepository? repository,
    String? familyId,
    void Function()? onMeaningfulAction,
  }) : _repository = repository ?? SafeRepository(familyId: familyId),
       _onMeaningfulAction = onMeaningfulAction;

  final SafeRepository _repository;
  final void Function()? _onMeaningfulAction;

  SafeDashboardData _data = SafeDashboardData();
  bool _loading = true;

  SafeDashboardData get data => _data;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    final loaded = await _repository.load();
    final reconciled = _normalizeScheduleData(_reconcileDailyState(loaded));
    if (!_sameDashboardState(loaded, reconciled)) {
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

  /// Одобрить выставление контракта на рынок (регулятор): без списания МН.
  Future<bool> approveMarketListingAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final contract = list[index];
    if (contract.approvedOnMarket) return true;
    final next = [...list];
    next[index] = SmartContractGoal(
      title: contract.title,
      currentCoins: contract.currentCoins,
      targetCoins: contract.targetCoins,
      iconDataName: contract.iconDataName,
      imagePath: contract.imagePath,
      sportEmoji: contract.sportEmoji,
      approvedOnMarket: true,
    );
    _data = normalized.copyWith(smartContracts: next);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Атлет получает награду по одобренному контракту на Рынке: списание МН и снятие контракта с рынка.
  /// Возвращает итоговую стоимость (с учётом скидки PRO >= 80%) или null, если индекс
  /// неверен, контракт ещё не одобрен регулятором или не хватает баланса.
  Future<int?> claimMarketContractAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return null;
    final contract = list[index];
    if (!contract.approvedOnMarket) return null;
    final discounted = effectiveMarketCost(
      contract.targetCoins,
      data: normalized,
    );
    if (normalized.balanceNc < discounted) return null;
    final next = [...list]..removeAt(index);
    _data = normalized.copyWith(
      balanceNc: normalized.balanceNc - discounted,
      smartContracts: next,
      contractsCount: next.length,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return discounted;
  }

  /// Удалить контракт с рынка без покупки (доступно атлету и регулятору).
  /// Возвращает `true`, если контракт успешно удален.
  Future<bool> removeMarketContractAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final next = [...list]..removeAt(index);
    _data = normalized.copyWith(smartContracts: next, contractsCount: next.length);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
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
    final normalizedCategories = _normalizeDepositCategories(categories);
    _data = _data.copyWith(
      depositCategories: normalizedCategories,
      contributionCostConfigured: true,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  Future<void> setScheduleConfigured(bool value) async {
    _data = _data.copyWith(scheduleConfigured: value);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Сохранить события графика вкладов.
  Future<void> setScheduleEvents(List<SafeScheduleEvent> events) async {
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final normalizedEvents = _normalizeScheduleEvents(events, categories);
    final validKeys = _validScheduleSlotKeys(normalizedEvents);
    final oldKeys = _data.scheduleSlotPhotoUploadedKeys.toSet();
    final pruned = _data.scheduleSlotPhotoUploadedKeys.where((key) {
      return _isValidPendingSlotKey(
        pendingKey: key,
        validScheduleKeys: validKeys,
        categories: categories,
      );
    }).toList();
    final dropped = oldKeys.difference(pruned.toSet());
    for (final k in dropped) {
      await _deleteProofFile(_data.scheduleSlotProofPhotoPaths[k]);
    }
    final nextPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    );
    for (final k in dropped) {
      nextPaths.remove(k);
    }
    _data = _data.copyWith(
      scheduleEvents: normalizedEvents,
      scheduleConfigured: normalizedEvents.isNotEmpty,
      scheduleSlotPhotoUploadedKeys: pruned,
      scheduleSlotProofPhotoPaths: nextPaths,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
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

  String? _firstPendingKeyForSlot(String slotBaseKey) {
    for (final pendingKey in _data.scheduleSlotPhotoUploadedKeys) {
      if (_pendingKeyMatchesSlot(pendingKey, slotBaseKey)) return pendingKey;
    }
    return null;
  }

  static String _buildPendingSlotKey(String slotBaseKey, DateTime submittedAt) {
    return '$slotBaseKey\x1f${submittedAt.microsecondsSinceEpoch}';
  }

  static bool _pendingKeyMatchesSlot(String pendingKey, String slotBaseKey) {
    return pendingKey == slotBaseKey ||
        _baseScheduleSlotKeyFromPendingKey(pendingKey) == slotBaseKey;
  }

  static String _baseScheduleSlotKeyFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return pendingKey;
    if (_isoDayPattern.hasMatch(parts.last) ||
        int.tryParse(parts.last) != null) {
      return parts.sublist(0, parts.length - 1).join('\x1f');
    }
    return pendingKey;
  }

  static bool _isValidPendingSlotKey({
    required String pendingKey,
    required Set<String> validScheduleKeys,
    required List<DepositCategory> categories,
  }) {
    final baseKey = _baseScheduleSlotKeyFromPendingKey(pendingKey);
    if (validScheduleKeys.contains(baseKey)) return true;
    return _isAlwaysActiveSubcategorySlotKey(baseKey, categories);
  }

  static bool _isAlwaysActiveSubcategorySlotKey(
    String slotBaseKey,
    List<DepositCategory> categories,
  ) {
    final parts = slotBaseKey.split('\x1f');
    if (parts.length != 6) return false;
    final categoryId = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: parts[0],
      subcategoryTitle: parts[1],
    );
    final hour = int.tryParse(parts[2]);
    final minute = int.tryParse(parts[3]);
    final reward = int.tryParse(parts[4]);
    final day = int.tryParse(parts[5]);
    if (hour != 0 || minute != 0 || reward == null || day == null) return false;
    if (day < 0 || day > 6) return false;
    for (final category in categories) {
      if (category.id != categoryId) continue;
      return category.subcategories.any(
        (sub) =>
            sub.active &&
            sub.title.trim() == parts[1].trim() &&
            sub.costMH == reward,
      );
    }
    return false;
  }

  static String? _submittedAtIsoFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return null;
    final suffix = parts.last;
    if (_isoDayPattern.hasMatch(suffix)) return suffix;
    final micros = int.tryParse(suffix);
    if (micros == null) return null;
    return DateTime.fromMicrosecondsSinceEpoch(micros).toIso8601String();
  }

  static final RegExp _isoDayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Атлет отправил фото по слоту — регулятор видит слот в аудите.
  /// [proofImagePath] — выбранный файл; копируется в каталог приложения, путь хранится до решения аудита.
  /// Возвращает `true`, если вклад поставлен в очередь на подтверждение (новый ключ).
  Future<bool> markScheduleSlotPhotoUploaded(
    SafeScheduleEvent event,
    int dayIndex, {
    required String proofImagePath,
  }) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _buildPendingSlotKey(baseKey, DateTime.now());
    if (_data.scheduleSlotPhotoUploadedKeys.contains(key)) return false;
    final dest = await _persistProofPhotoCopy(
      slotKey: key,
      sourcePath: proofImagePath,
    );
    if (dest == null) return false;
    final nextPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..[key] = dest;
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: [
        ..._data.scheduleSlotPhotoUploadedKeys,
        key,
      ],
      scheduleSlotProofPhotoPaths: nextPaths,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Подтвердить вклад по конкретному слоту календаря:
  /// удалить его из очереди аудита и начислить награду.
  Future<int?> approveUploadedScheduleSlot(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _firstPendingKeyForSlot(baseKey);
    if (key == null) return null;
    final proofPath = _data.scheduleSlotProofPhotoPaths[key];
    await _deleteProofFile(proofPath);
    final photoPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..remove(key);
    final remaining = [..._data.scheduleSlotPhotoUploadedKeys]..remove(key);
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: remaining,
      scheduleSlotProofPhotoPaths: photoPaths,
    );
    _appendAuditHistoryEntry(
      event: stored,
      dayIndex: dayIndex,
      submittedAtIso: _submittedAtIsoFromPendingKey(key),
      decision: AuditDecision.approved,
    );
    final rewarded = await approveContribution(
      baseRewardNc: stored.rewardMH,
      decrementPending: true,
    );
    _notifyMeaningfulAction();
    return rewarded;
  }

  /// Отклонить вклад по слоту: убрать из текущего аудита и вернуть атлету на доработку.
  Future<bool> rejectUploadedScheduleSlot(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _firstPendingKeyForSlot(baseKey);
    if (key == null) return false;
    final proofPath = _data.scheduleSlotProofPhotoPaths[key];
    await _deleteProofFile(proofPath);
    final photoPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..remove(key);
    final remaining = [..._data.scheduleSlotPhotoUploadedKeys]..remove(key);
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: remaining,
      scheduleSlotProofPhotoPaths: photoPaths,
      pendingDepositsCount: math.max(0, _data.pendingDepositsCount - 1),
    );
    _appendAuditHistoryEntry(
      event: stored,
      dayIndex: dayIndex,
      submittedAtIso: _submittedAtIsoFromPendingKey(key),
      decision: AuditDecision.rejected,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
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

  /// Находит событие в сохранённом графике по слоту (день + время + подкатегория + награда),
  /// с учётом разных способов записи [categoryId] (индекс, legacy, канонический id).
  SafeScheduleEvent? _findScheduleEventForSlot(
    SafeScheduleEvent ref,
    int dayIndex,
  ) {
    if (dayIndex < 0 || dayIndex > 6) return null;
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final refCat = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: ref.categoryId,
      subcategoryTitle: ref.subcategoryTitle,
    );
    final refTitle = ref.subcategoryTitle.trim();
    for (final e in _data.scheduleEvents) {
      if (!e.dayIndices.contains(dayIndex)) continue;
      final eCat = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
      );
      if (eCat != refCat) continue;
      if (e.subcategoryTitle.trim() != refTitle) continue;
      if (e.hour != ref.hour || e.minute != ref.minute) continue;
      if (e.rewardMH != ref.rewardMH) continue;
      return e;
    }
    return null;
  }

  SafeScheduleEvent _buildAdHocSlotEvent(SafeScheduleEvent ref, int dayIndex) {
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final categoryId = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: ref.categoryId,
      subcategoryTitle: ref.subcategoryTitle,
    );
    return SafeScheduleEvent(
      dayIndices: [dayIndex],
      categoryId: categoryId,
      subcategoryTitle: ref.subcategoryTitle.trim(),
      hour: ref.hour,
      minute: ref.minute,
      rewardMH: ref.rewardMH,
    );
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
    _notifyMeaningfulAction();
  }

  /// Отклонить запрос атлета без публикации на рынке.
  Future<bool> rejectContractRequest({required int requestIndex}) async {
    final pending = _data.pendingContractRequests;
    if (requestIndex < 0 || requestIndex >= pending.length) return false;
    final nextPending = [...pending]..removeAt(requestIndex);
    _data = _data.copyWith(pendingContractRequests: nextPending);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Подтвердить запрос атлета: убрать из очереди и выложить контракт на рынок.
  Future<bool> confirmContractRequest({
    required int requestIndex,
    required int targetCoins,
  }) async {
    final pending = _data.pendingContractRequests;
    if (requestIndex < 0 || requestIndex >= pending.length) return false;
    if (targetCoins < 1) return false;
    final item = pending[requestIndex];
    final nextPending = [...pending]..removeAt(requestIndex);
    final goal = SmartContractGoal(
      title: item.rewardName,
      currentCoins: 0,
      targetCoins: targetCoins,
      imagePath: item.imagePath,
      sportEmoji: item.sportEmoji,
    );
    final nextContracts = [..._data.smartContracts, goal];
    _data = _data.copyWith(
      pendingContractRequests: nextPending,
      smartContracts: nextContracts,
      contractsCount: nextContracts.length,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Добавить новый запрос контракта от атлета для просмотра регулятором.
  Future<void> addContractRequest({
    required String rewardName,
    String? imagePath,
    String? sportEmoji,
  }) async {
    final trimmed = rewardName.trim();
    if (trimmed.isEmpty) return;
    final next = [
      ..._data.pendingContractRequests,
      ContractRequestItem(
        rewardName: trimmed,
        imagePath: imagePath,
        sportEmoji: sportEmoji,
        requestedAtIso: DateTime.now().toIso8601String(),
      ),
    ];
    _data = _data.copyWith(pendingContractRequests: next);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Полный сброс сейфа до дефолтных значений (NC, контракты, расписание, фото).
  Future<void> resetAllToDefaults() async {
    await _deleteAllAuditProofStorage();
    await _repository.clearAll(includeLegacy: true);
    _data = SafeDashboardData();
    await _repository.save(_data);
    notifyListeners();
  }

  Future<void> _deleteProofFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static void _deleteProofFileSync(String? path) {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  Future<String?> _persistProofPhotoCopy({
    required String slotKey,
    required String sourcePath,
  }) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return null;
      final support = await getApplicationSupportDirectory();
      final dir = Directory(join(support.path, 'schedule_audit_proofs'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final digest = sha256.convert(utf8.encode(slotKey)).toString();
      final destPath = join(dir.path, '$digest.jpg');
      await src.copy(destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteAllAuditProofStorage() async {
    for (final p in _data.scheduleSlotProofPhotoPaths.values) {
      await _deleteProofFile(p);
    }
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(join(support.path, 'schedule_audit_proofs'));
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// Состояние серии и PRO при смене календарного дня относительно последнего вклада.
  ///
  /// Граница «дня» — локальная полночь (00:00): не сделал вклад в календарный
  /// день D → в 00:00 D+1 списывается 1% PRO. При открытии приложения догоняем
  /// все пропущенные дни с [lastApproved+1] по [today−1] (якорь
  /// [lastTwoDayMissPenaltyAnchorDateIso] — последний учтённый пропущенный день).
  /// Стрик сбрасывается после [daysSince] >= 3.
  static SafeDashboardData _reconcileDailyState(SafeDashboardData data) {
    final lastApproved = _parseIsoDate(data.lastApprovedContributionDateIso);
    if (lastApproved == null) return data;
    final today = _dateOnly(DateTime.now());
    final daysSince = _daysBetween(lastApproved, today);

    final resetStreak = daysSince >= 3 && data.streakDays > 0;

    var nextPro = data.proPercent;
    String? nextPenaltyAnchor = data.lastTwoDayMissPenaltyAnchorDateIso;

    if (daysSince >= 1) {
      final firstMissedDay = lastApproved.add(const Duration(days: 1));
      final lastMissedDayToPenalize = today.subtract(const Duration(days: 1));
      if (!firstMissedDay.isAfter(lastMissedDayToPenalize)) {
        final anchor = _parseIsoDate(data.lastTwoDayMissPenaltyAnchorDateIso);
        var firstToApply = firstMissedDay;
        if (anchor != null &&
            !anchor.isBefore(firstMissedDay) &&
            !anchor.isAfter(lastMissedDayToPenalize)) {
          firstToApply = anchor.add(const Duration(days: 1));
        }
        if (!firstToApply.isAfter(lastMissedDayToPenalize)) {
          final missedDaysCount =
              _daysBetween(firstToApply, lastMissedDayToPenalize) + 1;
          nextPro = (data.proPercent - missedDaysCount * 0.01).clamp(0.0, 1.0);
          nextPenaltyAnchor = _isoDate(lastMissedDayToPenalize);
        }
      }
    }

    if (!resetStreak &&
        nextPro == data.proPercent &&
        nextPenaltyAnchor == data.lastTwoDayMissPenaltyAnchorDateIso) {
      return data;
    }

    return data.copyWith(
      streakDays: resetStreak ? 0 : data.streakDays,
      proPercent: nextPro,
      lastTwoDayMissPenaltyAnchorDateIso: nextPenaltyAnchor,
    );
  }

  static bool _sameProgressState(SafeDashboardData a, SafeDashboardData b) {
    return a.streakDays == b.streakDays &&
        a.proPercent == b.proPercent &&
        a.lastTwoDayMissPenaltyAnchorDateIso ==
            b.lastTwoDayMissPenaltyAnchorDateIso;
  }

  static bool _sameDashboardState(SafeDashboardData a, SafeDashboardData b) {
    return jsonEncode(a.toJson()) == jsonEncode(b.toJson());
  }

  static SafeDashboardData _normalizeScheduleData(SafeDashboardData data) {
    final normalizedCategories = data.depositCategories.isNotEmpty
        ? _normalizeDepositCategories(data.depositCategories)
        : const <DepositCategory>[];
    final categories = normalizedCategories.isNotEmpty
        ? normalizedCategories
        : defaultDepositCategories;
    final normalizedEvents = _normalizeScheduleEvents(
      data.scheduleEvents,
      categories,
    );
    final validKeys = _validScheduleSlotKeys(normalizedEvents);
    final prunedKeys = data.scheduleSlotPhotoUploadedKeys.where((key) {
      return _isValidPendingSlotKey(
        pendingKey: key,
        validScheduleKeys: validKeys,
        categories: categories,
      );
    }).toList();
    final prunedKeySet = prunedKeys.toSet();
    for (final e in data.scheduleSlotProofPhotoPaths.entries) {
      if (!prunedKeySet.contains(e.key)) {
        _deleteProofFileSync(e.value);
      }
    }
    final prunedPaths = <String, String>{};
    for (final k in prunedKeys) {
      final p = data.scheduleSlotProofPhotoPaths[k];
      if (p != null) prunedPaths[k] = p;
    }
    return data.copyWith(
      depositCategories: normalizedCategories,
      scheduleEvents: normalizedEvents,
      scheduleConfigured: normalizedEvents.isNotEmpty,
      scheduleSlotPhotoUploadedKeys: prunedKeys,
      scheduleSlotProofPhotoPaths: prunedPaths,
      // Очередь аудита = ключи слотов с фото; счётчик не должен расходиться (миграция после багов).
      pendingDepositsCount: prunedKeys.length,
    );
  }

  static List<DepositCategory> _normalizeDepositCategories(
    List<DepositCategory> categories,
  ) {
    return categories.map((c) {
      final normalizedId = canonicalDepositCategoryIdForCategory(
        rawCategoryId: c.id,
        title: c.title,
      );
      return c.copyWith(id: normalizedId);
    }).toList();
  }

  static List<SafeScheduleEvent> _normalizeScheduleEvents(
    List<SafeScheduleEvent> events,
    List<DepositCategory> categories,
  ) {
    return events.map((e) {
      final normalizedDays =
          e.dayIndices.where((d) => d >= 0 && d <= 6).toSet().toList()..sort();
      final normalizedCategoryId = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
      );
      return SafeScheduleEvent(
        dayIndices: normalizedDays,
        categoryId: normalizedCategoryId,
        subcategoryTitle: e.subcategoryTitle.trim(),
        hour: e.hour,
        minute: e.minute,
        rewardMH: e.rewardMH,
      );
    }).toList();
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

  /// После 09:00: пересчёт за вчера, push и запись в историю пушей.
  Future<void> catchUpDailySummaryIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!DailySummaryScheduler.isPastTodaySummaryTime()) return;

    final yesterday = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final yesterdayIso = _isoDate(yesterday);
    if (_data.lastDailySummarySentForDateIso == yesterdayIso) return;

    final stats = YesterdayCompletionStats.compute(_data, forDate: yesterday);
    if (stats == null || stats.plannedCount == 0) return;

    final body = CompanionNotificationCopy.dailySummaryBody(
      companionId: companionId,
      completionPercent: stats.completionPercent,
      isRegulator: isRegulator,
    );

    await DailySummaryScheduler.showNow(
      companionId: companionId,
      isRegulator: isRegulator,
      completionPercent: stats.completionPercent,
    );

    final entry = DailySummaryPushEntry(
      summaryForDateIso: yesterdayIso,
      completionPercent: stats.completionPercent,
      plannedCount: stats.plannedCount,
      completedCount: stats.completedCount,
      sentAtIso: DateTime.now().toIso8601String(),
      companionId: companionId,
      notificationBody: body,
    );
    _data = _data.copyWith(
      dailySummaryHistory: [entry, ..._data.dailySummaryHistory],
      lastDailySummarySentForDateIso: yesterdayIso,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  void _appendAuditHistoryEntry({
    required SafeScheduleEvent event,
    required int dayIndex,
    String? submittedAtIso,
    required AuditDecision decision,
  }) {
    final entry = AuditHistoryEntry(
      categoryId: event.categoryId,
      subcategoryTitle: event.subcategoryTitle,
      dayIndex: dayIndex,
      hour: event.hour,
      minute: event.minute,
      rewardMH: event.rewardMH,
      submittedAtIso: submittedAtIso,
      decidedAtIso: DateTime.now().toIso8601String(),
      decision: decision,
    );
    _data = _data.copyWith(auditHistory: [entry, ..._data.auditHistory]);
  }

  void _notifyMeaningfulAction() {
    _onMeaningfulAction?.call();
  }
}
