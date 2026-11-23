import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/auth_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Lupa Password ColorFit.
class ForgotPasswordView extends GetView<AuthController> {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lupa Kata Sandi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textNavy, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                const Text(
                  'Atur Ulang Kata Sandi',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Masukkan email akun Anda. Kami akan mengirimkan tautan untuk mengatur ulang kata sandi.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 24),
                AppCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Email',
                        style: TextStyle(color: AppTheme.textNavy, fontSize: 14, fontWeight: FontWeight.w700),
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
                      Obx(() {
                        final msg = controller.errorMessage.value;
                        if (msg.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(msg, style: const TextStyle(color: AppTheme.error, fontSize: 13)),
                        );
                      }),
                      const SizedBox(height: 24),
                      Obx(() => PrimaryButton(
                            text: 'Kirim Tautan Reset',
                            isLoading: controller.isLoading,
                            onPressed: controller.sendResetEmail,
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
