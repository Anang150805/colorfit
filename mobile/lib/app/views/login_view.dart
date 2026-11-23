import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/auth_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/colorfit_logo.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Masuk / Login ColorFit.
class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const ColorFitLogo(size: 84),
                  const SizedBox(height: 16),
                  const Text(
                    'ColorFit',
                    style: TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Masuk untuk melanjutkan analisis warna Anda',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Kartu Form Login
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Email',
                          style: TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: controller.emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'nama@email.com',
                            prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primaryGradientStart),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Kata Sandi',
                          style: TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Obx(() => TextField(
                              controller: controller.passwordController,
                              obscureText: !controller.isPasswordVisible.value,
                              decoration: InputDecoration(
                                hintText: 'Minimal 6 karakter',
                                prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryGradientStart),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    controller.isPasswordVisible.value
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppTheme.textLight,
                                  ),
                                  onPressed: controller.togglePasswordVisibility,
                                ),
                              ),
                            )),
                        const SizedBox(height: 12),
                        // Tautan Lupa Password
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: () => Get.toNamed(Routes.FORGOT_PASSWORD),
                            child: const Text(
                              'Lupa kata sandi?',
                              style: TextStyle(
                                color: AppTheme.primaryGradientStart,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        // Pesan Error
                        Obx(() {
                          final msg = controller.errorMessage.value;
                          if (msg.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              msg,
                              style: const TextStyle(color: AppTheme.error, fontSize: 13),
                            ),
                          );
                        }),
                        const SizedBox(height: 24),
                        Obx(() => PrimaryButton(
                              text: 'Masuk',
                              isLoading: controller.isLoading,
                              onPressed: controller.login,
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Tautan Pindah ke Registrasi
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () => Get.toNamed(Routes.REGISTER),
                        child: const Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            color: AppTheme.primaryGradientStart,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
