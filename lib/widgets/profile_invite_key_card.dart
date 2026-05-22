import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/family_models.dart';
import '../models/user_profile.dart';
import '../providers/family_provider.dart';

/// Компактная строка «ключ: …» рядом с именем в профиле / баннере.
class ProfileInviteKeyLine extends StatelessWidget {
  const ProfileInviteKeyLine({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final family = context.watch<FamilyProvider>().family;
    final code = ProfileInviteKeyLogic.resolveCode(profile, family);
    if (code == null) return const SizedBox.shrink();

    final green = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: code));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ключ скопирован'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Text(
        'ключ: $code',
        style: TextStyle(
          color: green.withOpacity(0.9),
          fontFamily: 'monospace',
          fontSize: 11,
          letterSpacing: 0.6,
        ),
        textAlign: TextAlign.end,
      ),
    );
  }
}

class ProfileInviteKeyLogic {
  static String? resolveCode(UserProfile profile, FamilyRecord? family) {
    if (family == null || family.isComplete) return null;
    if (!isCreator(profile, family)) return null;

    final fromProfile = profile.lastInviteCode?.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    return family.storedInviteCode?.trim();
  }

  static bool isCreator(UserProfile profile, FamilyRecord family) {
    if (profile.isRegulator && family.createdBy == InviteTargetRole.regulator) {
      return true;
    }
    if (profile.isAthlete && family.createdBy == InviteTargetRole.athlete) {
      return true;
    }
    return false;
  }
}
