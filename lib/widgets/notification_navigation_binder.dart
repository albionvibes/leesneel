import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../notifications/notification_navigation_bridge.dart';
import '../providers/bottom_nav_provider.dart';
import '../providers/notification_navigation_provider.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';

/// Связывает провайдеры с [NotificationNavigationBridge] после mount.
class NotificationNavigationBinder extends StatefulWidget {
  const NotificationNavigationBinder({super.key, required this.child});

  final Widget child;

  @override
  State<NotificationNavigationBinder> createState() =>
      _NotificationNavigationBinderState();
}

class _NotificationNavigationBinderState extends State<NotificationNavigationBinder>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    NotificationNavigationBridge.bind(
      bottomNav: context.read<BottomNavProvider>(),
      notificationNav: context.read<NotificationNavigationProvider>(),
      safe: context.read<SafeProvider>(),
      user: context.read<UserProvider>(),
    );
  }

  @override
  void dispose() {
    NotificationNavigationBridge.unbind();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationNavigationBridge.applyPending();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
