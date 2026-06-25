import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/bottom_nav_provider.dart';
import '../providers/family_provider.dart';
import '../providers/notification_navigation_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/notification_navigation_binder.dart';
import '../widgets/notification_sync_listener.dart';
import 'main_screen.dart';

/// Основное приложение после онбординга (профиль — из корневого [UserProvider]).
class AuthenticatedShell extends StatelessWidget {
  const AuthenticatedShell({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    final profile = user.profile!;
    final familyId = profile.familyId;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => NotificationNavigationProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => BottomNavProvider(
            initialIndex: user.initialNavIndex,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => FamilyProvider()..loadForFamilyId(familyId),
        ),
        ChangeNotifierProvider(
          create: (ctx) => SafeProvider(
            familyId: familyId,
            onMeaningfulAction: () {
              ctx.read<UserProvider>().recordMeaningfulAction();
            },
          )..load(),
        ),
      ],
      child: const NotificationNavigationBinder(
        child: NotificationSyncListener(
          child: MainScreen(),
        ),
      ),
    );
  }
}
