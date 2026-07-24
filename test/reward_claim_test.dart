import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:leesneel/models/safe_dashboard_data.dart';
import 'package:leesneel/providers/safe_provider.dart';
import 'package:leesneel/repositories/safe_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<SafeProvider> providerWithApprovedContract({
    required int balanceNc,
    required int targetCoins,
    String title = 'Новые бутсы',
  }) async {
    final repo = SafeRepository();
    await repo.save(
      SafeDashboardData(
        balanceNc: balanceNc,
        smartContracts: [
          SmartContractGoal(
            title: title,
            currentCoins: 0,
            targetCoins: targetCoins,
            approvedOnMarket: true,
          ),
        ],
      ),
    );
    final provider = SafeProvider(repository: repo);
    await provider.load();
    return provider;
  }

  group('requestRewardClaim (SPO-164)', () {
    test('creates a pending request and does NOT touch balance/market',
        () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );

      final ok = await provider.requestRewardClaim(0);

      expect(ok, isTrue);
      expect(provider.data.balanceNc, 100);
      expect(provider.data.smartContracts, hasLength(1));
      expect(provider.data.rewardClaimRequests, hasLength(1));
      expect(provider.data.rewardClaimRequests.single.isPending, isTrue);
      expect(
        provider.hasPendingRewardClaim(provider.data.smartContracts.single),
        isTrue,
      );
    });

    test('returns false and creates nothing when balance is insufficient',
        () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 50,
        targetCoins: 100,
      );

      final ok = await provider.requestRewardClaim(0);

      expect(ok, isFalse);
      expect(provider.data.rewardClaimRequests, isEmpty);
    });

    test('calling twice for the same contract does not duplicate the request',
        () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );

      await provider.requestRewardClaim(0);
      await provider.requestRewardClaim(0);

      expect(provider.data.rewardClaimRequests, hasLength(1));
    });
  });

  group('confirmRewardClaim (SPO-164)', () {
    test('approves: deducts balance and removes the contract from market',
        () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );
      await provider.requestRewardClaim(0);
      final key = provider.data.rewardClaimRequests.single.contractKey;

      final result = await provider.confirmRewardClaim(contractKey: key);

      expect(result.outcome, RewardClaimConfirmOutcome.approved);
      expect(result.spent, 100);
      expect(provider.data.balanceNc, 0);
      expect(provider.data.smartContracts, isEmpty);
      expect(provider.data.rewardClaimRequests.single.isApproved, isTrue);
      expect(provider.data.rewardClaimRequests.single.spentCoins, 100);
    });

    test(
        'blocks confirmation when balance dropped below cost since the request '
        '(resolved design: block with warning, do not go negative)', () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );
      await provider.requestRewardClaim(0);
      final key = provider.data.rewardClaimRequests.single.contractKey;

      // Athlete spends the balance elsewhere between request and confirmation:
      // persist a lower balance directly and reload, simulating a concurrent spend.
      final drained = provider.data.copyWith(balanceNc: 20);
      await SafeRepository().save(drained);
      await provider.load();

      final result = await provider.confirmRewardClaim(contractKey: key);

      expect(result.outcome, RewardClaimConfirmOutcome.insufficientFunds);
      expect(result.spent, isNull);
      // Nothing changed: contract still on market, request still pending.
      expect(provider.data.smartContracts, hasLength(1));
      expect(provider.data.rewardClaimRequests.single.isPending, isTrue);
      expect(provider.data.balanceNc, 20);
    });

    test('returns notFound when the contract was deleted meanwhile', () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );
      await provider.requestRewardClaim(0);
      final key = provider.data.rewardClaimRequests.single.contractKey;

      await provider.removeMarketContractAt(0);

      final result = await provider.confirmRewardClaim(contractKey: key);

      expect(result.outcome, RewardClaimConfirmOutcome.notFound);
    });
  });

  group('rejectRewardClaim (SPO-164)', () {
    test('rejects without touching balance; contract stays on market',
        () async {
      final provider = await providerWithApprovedContract(
        balanceNc: 100,
        targetCoins: 100,
      );
      await provider.requestRewardClaim(0);
      final key = provider.data.rewardClaimRequests.single.contractKey;

      final ok = await provider.rejectRewardClaim(contractKey: key);

      expect(ok, isTrue);
      expect(provider.data.balanceNc, 100);
      expect(provider.data.smartContracts, hasLength(1));
      expect(provider.data.rewardClaimRequests.single.isRejected, isTrue);
      expect(
        provider.hasPendingRewardClaim(provider.data.smartContracts.single),
        isFalse,
      );
    });
  });
}
