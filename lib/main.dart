import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'notifications/local_notifications_service.dart';
import 'providers/user_provider.dart';
import 'screens/authenticated_shell.dart';
import 'screens/role_selection_page.dart';
import 'widgets/leesneel_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationsService.instance.initialize();
  runApp(const LeesneelApp());
}

class LeesneelApp extends StatelessWidget {
  const LeesneelApp({super.key});

  static final ThemeData _theme = (() {
    final darkBase = ThemeData.dark();
    final manropeFontFamily = GoogleFonts.manrope().fontFamily;

    return ThemeData(
      brightness: Brightness.dark,
      fontFamily: manropeFontFamily,
      scaffoldBackgroundColor: const Color(0xFF080D2A),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF16FF76),
        secondary: Color(0xFF16FF76),
        surface: Color(0xFF080D2A),
      ),
      textTheme: GoogleFonts.manropeTextTheme(darkBase.textTheme),
      primaryTextTheme: GoogleFonts.manropeTextTheme(darkBase.primaryTextTheme),
    );
  })();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UserProvider()..load(),
      child: MaterialApp(
        title: 'Leesneel',
        debugShowCheckedModeBanner: false,
        theme: _theme,
        home: const _AppRoot(),
      ),
    );
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();

    if (user.loading) {
      return const Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            LeesneelBackground(),
            Center(
              child: CircularProgressIndicator(
                color: Color(0xFF16FF76),
              ),
            ),
          ],
        ),
      );
    }

    if (user.isOnboarded) {
      return AuthenticatedShell(
        key: ValueKey(
          '${user.profile!.userId}_${user.profile!.familyId}',
        ),
      );
    }

    return const RoleSelectionPage();
  }
}
