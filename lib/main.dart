import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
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

  static final ThemeData _theme = buildAppTheme();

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
