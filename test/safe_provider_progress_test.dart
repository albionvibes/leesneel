import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:leesneel/models/safe_dashboard_data.dart';
import 'package:leesneel/providers/safe_provider.dart';
import 'package:leesneel/repositories/safe_repository.dart';

int _dayIndexOf(DateTime date) {
  final weekday = date.weekday;
  return weekday == DateTime.sunday ? 6 : weekday - 1;
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

// SafeProvider._parseIsoDate expects a plain yyyy-MM-dd string (no time
// component) - mirror SafeProvider._isoDate here for test fixtures.
String _isoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('PRO% penalty is schedule-aware (SPO-169)', () {
    test('only calendar days with a planned event are penalized', () async {
      final today = _dateOnly(DateTime.now());
      final lastApproved = today.subtract(const Duration(days: 5));
      // Missed range (checked at reconcile time): lastApproved+1 .. today-1
      // = 4 calendar days.
      final missedDays = List.generate(
        4,
        (i) => lastApproved.add(Duration(days: i + 1)),
      );
      // Only schedule events on the weekdays of missedDays[0] and missedDays[2].
      final scheduledDayIndices = {
        _dayIndexOf(missedDays[0]),
        _dayIndexOf(missedDays[2]),
      };
      final events = scheduledDayIndices
          .map(
            (dayIndex) => SafeScheduleEvent(
              dayIndices: [dayIndex],
              categoryId: 'sport',
              subcategoryTitle: 'Тренировка',
              hour: 8,
              minute: 0,
              rewardMH: 10,
            ),
          )
          .toList();
      // Expected penalized days = count of missedDays whose weekday is scheduled.
      final expectedPenalizedCount = missedDays
          .where((d) => scheduledDayIndices.contains(_dayIndexOf(d)))
          .length;

      final repo = SafeRepository();
      await repo.save(
        SafeDashboardData(
          proPercent: 0.5,
          scheduleEvents: events,
          scheduleConfigured: true,
          lastApprovedContributionDateIso: _isoDate(lastApproved),
        ),
      );

      final provider = SafeProvider(repository: repo);
      await provider.load();

      final expectedPro = (0.5 - expectedPenalizedCount * 0.01)
          .clamp(0.0, 1.0);
      expect(provider.data.proPercent, closeTo(expectedPro, 0.0001));
    });

    test('no scheduled events in the missed range leaves PRO% unchanged',
        () async {
      final today = _dateOnly(DateTime.now());
      final lastApproved = today.subtract(const Duration(days: 5));
      // Schedule only on a weekday that does NOT occur in the missed range:
      // use every weekday except the ones covered by missedDays to be safe,
      // simplest is an empty schedule entirely.
      final repo = SafeRepository();
      await repo.save(
        SafeDashboardData(
          proPercent: 0.5,
          scheduleEvents: const [],
          lastApprovedContributionDateIso: _isoDate(lastApproved),
        ),
      );

      final provider = SafeProvider(repository: repo);
      await provider.load();

      expect(provider.data.proPercent, closeTo(0.5, 0.0001));
    });
  });

  group('Reward request only becomes push-eligible after regulator confirms (SPO-163)', () {
    test('addContractRequest does not touch smartContracts', () async {
      final repo = SafeRepository();
      final provider = SafeProvider(repository: repo);
      await provider.load();

      await provider.addContractRequest(rewardName: 'Новые бутсы');

      expect(provider.data.smartContracts, isEmpty);
      expect(provider.data.pendingContractRequests, hasLength(1));
    });

    test('confirmContractRequest creates an approved market contract',
        () async {
      final repo = SafeRepository();
      final provider = SafeProvider(repository: repo);
      await provider.load();

      await provider.addContractRequest(rewardName: 'Новые бутсы');
      final requestedAtIso =
          provider.data.pendingContractRequests.single.requestedAtIso;

      final ok = await provider.confirmContractRequest(
        requestedAtIso: requestedAtIso,
        targetCoins: 100,
      );

      expect(ok, isTrue);
      expect(provider.data.pendingContractRequests, isEmpty);
      expect(provider.data.smartContracts, hasLength(1));
      expect(provider.data.smartContracts.single.approvedOnMarket, isTrue);
    });
  });
}
