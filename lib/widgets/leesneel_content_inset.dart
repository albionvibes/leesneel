import 'package:flutter/material.dart';

import '../theme/leesneel_layout.dart';

/// [SafeArea] и горизонтальный [LeesneelLayout.gutter].
/// Фон на весь экран держите в [Stack] под этим виджетом.
class LeesneelContentInset extends StatelessWidget {
  const LeesneelContentInset({
    super.key,
    required this.child,
    this.bottom = 0,
  });

  final Widget child;

  /// Дополнительный отступ снизу (например нижняя навигация в [MainScreen]).
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          LeesneelLayout.gutter,
          0,
          LeesneelLayout.gutter,
          bottom,
        ),
        child: child,
      ),
    );
  }
}
