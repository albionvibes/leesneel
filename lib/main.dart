import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'providers/bottom_nav_provider.dart';
import 'providers/safe_provider.dart';
import 'providers/user_provider.dart';
import 'screens/main_screen.dart';
import 'screens/role_selection_page.dart';
import 'widgets/leesneel_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
        background: Color(0xFF080D2A),
        surface: Color(0xFF0D1016),
      ),
      textTheme: GoogleFonts.manropeTextTheme(darkBase.textTheme),
      primaryTextTheme: GoogleFonts.manropeTextTheme(darkBase.primaryTextTheme),
    );
  })();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => UserProvider()..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Leesneel',
        debugShowCheckedModeBanner: false,
        theme: _theme,
        home: Consumer<UserProvider>(
          builder: (_, user, __) {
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
              return MultiProvider(
                providers: [
                  ChangeNotifierProvider(
                    create: (_) => BottomNavProvider(),
                  ),
                  ChangeNotifierProvider(
                    create: (_) => SafeProvider()..load(),
                  ),
                ],
                child: const MainScreen(),
              );
            }
            return const RoleSelectionPage();
          },
        ),
      ),
    );
  }
}
