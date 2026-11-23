import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/auth_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/colorfit_logo.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Registrasi Akun ColorFit.
class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textNavy, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                children: [
                  const ColorFitLogo(size: 72),
                  const SizedBox(height: 12),
                  const Text(
                    'Buat Akun Baru',
                    style: TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Mulai eksplorasi harmoni warna pakaian Anda',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  AppCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nama Lengkap',
                          style: TextStyle(color: AppTheme.textNavy, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: controller.nameController,
                          decoration: const InputDecoration(
                            hintText: 'Nama Anda',
                            prefixIcon: Icon(Icons.person_outline, color: AppTheme.primaryGradientStart),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Email',
                          style: TextStyle(color: AppTheme.textNavy, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: controller.emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'nama@email.com',
                            prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primaryGradientStart),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Kata Sandi',
                          style: TextStyle(color: AppTheme.textNavy, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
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
                        const SizedBox(height: 14),
                        const Text(
                          'Konfirmasi Kata Sandi',
                          style: TextStyle(color: AppTheme.textNavy, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Obx(() => TextField(
                              controller: controller.confirmPasswordController,
                              obscureText: !controller.isConfirmVisible.value,
                              decoration: InputDecoration(
                                hintText: 'Ulangi kata sandi',
                                prefixIcon: const Icon(Icons.lock_reset_outlined, color: AppTheme.primaryGradientStart),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    controller.isConfirmVisible.value
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppTheme.textLight,
                                  ),
                                  onPressed: controller.toggleConfirmVisibility,
                                ),
                              ),
                            )),
                        // Pesan Error
                        Obx(() {
                          final msg = controller.errorMessage.value;
                          if (msg.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Text(
                              msg,
                              style: const TextStyle(color: AppTheme.error, fontSize: 13),
                            ),
                          );
                        }),
                        const SizedBox(height: 20),
                        Obx(() => PrimaryButton(
                              text: 'Daftar',
                              isLoading: controller.isLoading,
                              onPressed: controller.register,
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Sudah punya akun? ', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: const Text(
                          'Masuk',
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
