import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/profile_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/undertone_chip.dart';

/// Halaman Profil Pengguna ColorFit sesuai Mockup.
class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        automaticallyImplyLeading: false,
      ),
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                // 1. Avatar dan Info Utama
                _buildAvatarSection(),
                const SizedBox(height: 24),

                // 2. Statistik Singkat (Undertone, Total Analisis)
                _buildStatCards(),
                const SizedBox(height: 24),

                // 3. Pengaturan & Aksi
                _buildActionCards(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Obx(() {
      final name = controller.name;
      final email = controller.email;

      return Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryGradientStart.withOpacity(0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 48),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ],
      );
    });
  }

  Widget _buildStatCards() {
    return Obx(() {
      final undertone = controller.undertone;
      final count = controller.analysisCount;

      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.all(16),
                onTap: () => Get.toNamed(Routes.UNDERTONE),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Undertone Kulit',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: UndertoneChip(undertone: undertone),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Total Analisis',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$count Foto',
                      style: const TextStyle(
                        color: AppTheme.textNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildActionCards() {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryGradientStart.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.palette_outlined, color: AppTheme.primaryGradientStart, size: 20),
            ),
            title: const Text(
              'Ubah Undertone Kulit',
              style: TextStyle(color: AppTheme.textNavy, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.textLight, size: 16),
            onTap: () => Get.toNamed(Routes.UNDERTONE),
          ),
          const Divider(color: AppTheme.cardBorder, height: 1, indent: 60),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.delete_sweep_outlined, color: Colors.orange, size: 20),
            ),
            title: const Text(
              'Hapus Semua Riwayat',
              style: TextStyle(color: AppTheme.textNavy, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            onTap: controller.clearAllHistory,
          ),
          const Divider(color: AppTheme.cardBorder, height: 1, indent: 60),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.error.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.logout_rounded, color: AppTheme.error, size: 20),
            ),
            title: const Text(
              'Keluar dari Akun',
              style: TextStyle(color: AppTheme.error, fontSize: 14, fontWeight: FontWeight.w700),
            ),
            onTap: controller.logout,
          ),
        ],
      ),
    );
  }
}