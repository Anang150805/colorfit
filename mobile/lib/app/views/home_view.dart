import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/home_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';
import 'package:mobile/app/widgets/section_header.dart';
import 'package:mobile/app/widgets/undertone_chip.dart';
import 'package:mobile/app/controllers/history_controller.dart';

/// Halaman Beranda ColorFit sesuai Tata Letak Mockup.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Bar Sapaan Pengguna
                _buildGreetingBar(),
                const SizedBox(height: 20),

                // 2. Banner Utama "Find the Colors That Suit You"
                _buildHeroBanner(),
                const SizedBox(height: 20),

                // 3. Kartu Undertone Terpilih
                _buildUndertoneCard(),
                const SizedBox(height: 24),

                // 4. Kartu Riwayat Analisis Terakhir
                _buildLatestAnalysisCard(),
                const SizedBox(height: 24),

                // 5. Sekilas Tentang ColorFit (3 Fitur / Ikon)
                _buildFeaturesOverview(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingBar() {
    return Obx(() {
      final name = controller.userName;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $name 👋',
                style: const TextStyle(
                  color: AppTheme.textNavy,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Yuk temukan warna pakaian terbaikmu!',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => Get.toNamed(Routes.PROFILE),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGradientStart.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 24),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildHeroBanner() {
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGradientStart.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'AI Color Stylist',
                        style: TextStyle(
                          color: AppTheme.primaryGradientStart,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Find the Colors That Suit You',
                      style: TextStyle(
                        color: AppTheme.textNavy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pindai pakaian dan dapatkan rekomendasi padu-padan cerdas berbasis undertone kulit Anda.',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Ilustrasi Gantungan Baju Elegan
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGradientStart.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.checkroom_rounded,
                  color: AppTheme.primaryGradientStart,
                  size: 42,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            text: 'Mulai Analisis',
            icon: Icons.camera_alt_rounded,
            height: 48,
            onPressed: () => Get.toNamed(Routes.UNDERTONE),
          ),
        ],
      ),
    );
  }

  Widget _buildUndertoneCard() {
    return Obx(() {
      final undertone = controller.userUndertone;
      return AppCard(
        padding: const EdgeInsets.all(18),
        onTap: () => Get.toNamed(Routes.UNDERTONE),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppUtils.getUndertoneColor(undertone).withOpacity(0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.palette_outlined,
                color: AppUtils.getUndertoneColor(undertone),
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Undertone Kulit Anda',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppUtils.getUndertoneLabel(undertone),
                    style: const TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.textLight, size: 16),
          ],
        ),
      );
    });
  }

  Widget _buildLatestAnalysisCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Riwayat Terakhir',
          actionText: 'Lihat Semua',
          onActionTap: () {
            // Pindah ke tab Riwayat (index 2) jika HistoryController terdaftar
            if (Get.isRegistered<HistoryController>()) {
              Get.find<HistoryController>().refreshHistories();
            }
            // Via shell tab
            Get.until((route) => route.settings.name == Routes.MAIN);
          },
        ),
        Obx(() {
          final item = controller.lastHistory;
          if (item == null) {
            return AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.history_rounded, size: 40, color: AppTheme.textLight.withOpacity(0.6)),
                    const SizedBox(height: 8),
                    const Text(
                      'Belum ada riwayat analisis',
                      style: TextStyle(color: AppTheme.textNavy, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pindai pakaian pertama Anda untuk melihat riwayat',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }

          final color = AppUtils.hexToColor(item.detected.hex);
          return AppCard(
            padding: const EdgeInsets.all(16),
            onTap: () {
              // Buka halaman rekomendasi AI dari data tersimpan
              Get.toNamed(Routes.AI_RECOMMENDATION, arguments: {'historyItem': item});
            },
            child: Row(
              children: [
                // Swatch Warna Terdeteksi
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.detected.name,
                        style: const TextStyle(
                          color: AppTheme.textNavy,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.detected.hex} • ${AppUtils.formatDateTime(item.createdAt)}',
                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                UndertoneChip(undertone: item.undertone),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFeaturesOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Sekilas Tentang ColorFit'),
        Row(
          children: [
            Expanded(
              child: _featureTile(
                Icons.center_focus_strong_rounded,
                'Deteksi Warna',
                'Computer Vision akurat di ruang CIELAB',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _featureTile(
                Icons.auto_awesome_rounded,
                'Rekomendasi AI',
                'KNN & Decision Tree on-device',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _featureTile(
                Icons.style_rounded,
                'Harmoni Warna',
                'Padu-padan sesuai teori warna estetis',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _featureTile(IconData icon, String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryGradientStart.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryGradientStart, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, height: 1.3),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
