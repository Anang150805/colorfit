import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/splash_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/widgets/colorfit_logo.dart';
import 'package:mobile/app/widgets/gradient_background.dart';

/// Halaman Splash Screen ColorFit.
class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 3),
              // Logo Utama
              const ColorFitLogo(size: 96),
              const SizedBox(height: 24),
              // Judul Aplikasi
              const Text(
                'ColorFit',
                style: TextStyle(
                  color: AppTheme.textNavy,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              // Slogan
              const Text(
                'Discover Your Best Outfit Colors',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(flex: 3),
              // Tiga Titik Indikator
              Obx(() {
                final activeIdx = controller.activeDotIndex.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final isActive = i == activeIdx;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: isActive ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive ? AppTheme.primaryGradientStart : AppTheme.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                );
              }),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
