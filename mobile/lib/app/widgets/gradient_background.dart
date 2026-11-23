import 'package:flutter/material.dart';
import 'package:mobile/app/core/theme.dart';

/// Latar belakang gradasi lavender muda ke putih sesuai panduan desain mockup.
class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.bgGradient,
      ),
      child: child,
    );
  }
}
