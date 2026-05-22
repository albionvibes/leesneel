import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:leesneel/models/family_models.dart';
import 'package:leesneel/repositories/family_repository.dart';
import 'package:leesneel/services/invite_code_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('regulator creates family and athlete redeems invite', () async {
    final repo = FamilyRepository();
    final created = await repo.createFamilyWithAthleteInvite(
      regulatorDisplayName: 'Родитель',
    );
    expect(InviteCodeService.isValidFormat(created.inviteCode), isTrue);

    final redeem = await repo.redeemInvite(
      plaintextCode: created.inviteCode,
      redeemerRole: InviteTargetRole.athlete,
      displayName: 'Чемпион',
    );
    expect(redeem.ok, isTrue);
    expect(redeem.familyId, created.familyId);
    expect(redeem.userId, isNot(created.userId));

    final family = await repo.getFamily(created.familyId);
    expect(family?.hasAthlete, isTrue);
    expect(family?.hasRegulator, isTrue);
    expect(family?.athleteDisplayName, 'Чемпион');
    expect(family?.regulatorUserId, created.userId);
    expect(family?.athleteUserId, redeem.userId);
  });

  test('athlete creates family and regulator redeems invite', () async {
    final repo = FamilyRepository();
    final created = await repo.createFamilyWithRegulatorInvite(
      athleteDisplayName: 'Чемпион',
    );

    final redeem = await repo.redeemInvite(
      plaintextCode: created.inviteCode,
      redeemerRole: InviteTargetRole.regulator,
      displayName: 'Родитель',
    );
    expect(redeem.ok, isTrue);

    final family = await repo.getFamily(created.familyId);
    expect(family?.hasAthlete, isTrue);
    expect(family?.hasRegulator, isTrue);
    expect(family?.athleteUserId, created.userId);
    expect(family?.regulatorUserId, redeem.userId);
    expect(family?.createdBy, InviteTargetRole.athlete);
  });

  test('wrong role cannot redeem invite', () async {
    final repo = FamilyRepository();
    final created = await repo.createFamilyWithAthleteInvite(
      regulatorDisplayName: 'Р',
    );
    final wrong = await repo.redeemInvite(
      plaintextCode: created.inviteCode,
      redeemerRole: InviteTargetRole.regulator,
      displayName: 'Другой',
    );
    expect(wrong.failure, RedeemInviteFailure.wrongRole);
  });

  test('redeem fails for used invite', () async {
    final repo = FamilyRepository();
    final created = await repo.createFamilyWithAthleteInvite(
      regulatorDisplayName: 'Р',
    );
    await repo.redeemAthleteInvite(
      plaintextCode: created.inviteCode,
      athleteDisplayName: 'А',
    );
    final second = await repo.redeemAthleteInvite(
      plaintextCode: created.inviteCode,
      athleteDisplayName: 'Б',
    );
    expect(second.failure, RedeemInviteFailure.alreadyUsed);
  });

  test('redeem fails for invalid format', () async {
    final repo = FamilyRepository();
    final result = await repo.redeemAthleteInvite(
      plaintextCode: 'bad',
      athleteDisplayName: 'А',
    );
    expect(result.failure, RedeemInviteFailure.invalidFormat);
  });
}
