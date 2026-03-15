import 'dart:ui';

import 'package:flutter/material.dart';

/// Фон приложения: картинка с лёгким блюром и полупрозрачным тёмно-синим слоем поверх.
class LeesneelBackground extends StatelessWidget {
  const LeesneelBackground({super.key});

  static const _darkBlue = Color(0xFF080D2A);
  static const _overlayOpacity = 0.84;
  static const _blurSigma = 2.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/img/wp.webp',
          fit: BoxFit.cover,
        ),
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
            child: Container(
              color: _darkBlue.withOpacity(_overlayOpacity),
            ),
          ),
        ),
      ],
    );
  }
}
