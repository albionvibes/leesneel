import '../models/family_models.dart';
import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../repositories/family_repository.dart';
import 'invite_code_service.dart';

class OnboardingLinkService {
  OnboardingLinkService({FamilyRepository? repository})
      : _families = repository ?? FamilyRepository();

  final FamilyRepository _families;

  InviteTargetRole _targetForRedeemer(AppRole role) =>
      role == AppRole.athlete
          ? InviteTargetRole.athlete
          : InviteTargetRole.regulator;

  Future<OnboardingData> setupFamily(OnboardingData data) async {
    final result = data.role == AppRole.regulator
        ? await _families.createFamilyWithAthleteInvite(
            regulatorDisplayName: data.displayName ?? '',
          )
        : await _families.createFamilyWithRegulatorInvite(
            athleteDisplayName: data.displayName ?? '',
          );
    return data.copyWith(
      familyId: result.familyId,
      userId: result.userId,
      lastInviteCode: result.inviteCode,
    );
  }

  Future<({OnboardingData? data, RedeemInviteFailure? failure})> redeemCode(
    OnboardingData data,
    String code,
  ) async {
    final redeem = await _families.redeemInvite(
      plaintextCode: code,
      redeemerRole: _targetForRedeemer(data.role),
      displayName: data.displayName ?? '',
    );
    if (!redeem.ok) {
      return (data: null, failure: redeem.failure);
    }
    return (
      data: data.copyWith(
        familyId: redeem.familyId,
        userId: redeem.userId,
        lastInviteCode: InviteCodeService.normalize(code),
      ),
      failure: null,
    );
  }

  InviteTargetRole expectedTargetForRole(AppRole role) =>
      _targetForRedeemer(role);
}
