import 'dart:ui';

import 'package:flutter/material.dart';

/// Стеклянная карточка с размытием фона (glassmorphism).
/// Используется на вкладках Сейф, Рынок и др.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius,
    this.border,
    this.padding,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  static const _blurSigma = 10.0;
  static const _glassColor = Color(0x0DFFFFFF); // ~5% white

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(16);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _glassColor,
            borderRadius: radius,
            border: border ?? Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: child,
        ),
      ),
    );
  }
}
