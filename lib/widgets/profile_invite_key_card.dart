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

    void copyCode() {
      Clipboard.setData(ClipboardData(text: code));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ключ скопирован'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    return GestureDetector(
      onTap: copyCode,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ключ: $code',
            style: TextStyle(
              color: green.withOpacity(0.9),
              fontFamily: 'monospace',
              fontSize: 11,
              letterSpacing: 0.6,
            ),
            textAlign: TextAlign.end,
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.copy_rounded,
            size: 14,
            color: green.withOpacity(0.9),
          ),
        ],
      ),
    );
  }
}

class ProfileInviteKeyLogic {
  /// Ключ семьи, привязанный к текущему профилю — показывается всегда,
  /// и создателю, и присоединившемуся, независимо от того, завершена ли
  /// связка семьи (isComplete больше не проверяем — семья почти всегда
  /// уже полная у активного пользователя, раньше это прятало ключ навсегда).
  static String? resolveCode(UserProfile profile, FamilyRecord? family) {
    final fromProfile = profile.lastInviteCode?.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    return family?.storedInviteCode?.trim();
  }
}
