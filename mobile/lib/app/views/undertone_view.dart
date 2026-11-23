import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/undertone_controller.dart';
import 'package:mobile/app/core/constants.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Pilih Undertone sesuai Mockup.
/// Menampilkan kartu Warm, Cool, Neutral beserta detail ciri kulit, perhiasan, dan pembuluh darah.
class UndertoneView extends GetView<UndertoneController> {
  const UndertoneView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Undertone'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textNavy, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ketahui Undertone Kulit Anda',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pilihan undertone ini menentukan akurasi rekomendasi palet warna pakaian terbaik untuk Anda.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      _buildUndertoneOption(
                        type: AppConstants.undertoneWarm,
                        title: 'Warm Undertone',
                        subtitle: 'Nuansa hangat keemasan',
                        veinColor: 'Kehijauan atau zaitun',
                        jewelry: 'Emas (Gold) tampak lebih menyatu',
                        sunReaction: 'Mudah kecokelatan saat terpapar matahari',
                        color: AppTheme.accentWarm,
                      ),
                      const SizedBox(height: 14),
                      _buildUndertoneOption(
                        type: AppConstants.undertoneCool,
                        title: 'Cool Undertone',
                        subtitle: 'Nuansa sejuk kemerahan/kebiruan',
                        veinColor: 'Kebiruan atau ungu',
                        jewelry: 'Perak (Silver) tampak lebih berkilau',
                        sunReaction: 'Cenderung mudah kemerahan / terbakar',
                        color: AppTheme.accentCool,
                      ),
                      const SizedBox(height: 14),
                      _buildUndertoneOption(
                        type: AppConstants.undertoneNeutral,
                        title: 'Neutral Undertone',
                        subtitle: 'Campuran seimbang antara hangat dan sejuk',
                        veinColor: 'Campuran biru dan kehijauan',
                        jewelry: 'Emas dan perak sama-sama serasi',
                        sunReaction: 'Kadang kemerahan lalu kecokelatan',
                        color: AppTheme.accentNeutral,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  text: 'Lanjutkan ke Pemindaian',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: controller.saveAndProceed,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUndertoneOption({
    required String type,
    required String title,
    required String subtitle,
    required String veinColor,
    required String jewelry,
    required String sunReaction,
    required Color color,
  }) {
    return Obx(() {
      final isSelected = controller.selectedUndertone.value == type;
      return GestureDetector(
        onTap: () => controller.selectUndertone(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? AppTheme.primaryGradientStart : AppTheme.cardBorder,
              width: isSelected ? 2.0 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected ? AppTheme.primaryGradientStart.withOpacity(0.15) : Colors.black.withOpacity(0.02),
                blurRadius: isSelected ? 16 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.circle, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: isSelected ? AppTheme.primaryGradientStart : AppTheme.textNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? AppTheme.primaryGradientStart : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? AppTheme.primaryGradientStart : AppTheme.textLight,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: AppTheme.cardBorder, height: 1),
              const SizedBox(height: 12),
              _featureRow(Icons.colorize_outlined, 'Urat Nadi:', veinColor),
              const SizedBox(height: 6),
              _featureRow(Icons.auto_awesome_outlined, 'Perhiasan:', jewelry),
              const SizedBox(height: 6),
              _featureRow(Icons.wb_sunny_outlined, 'Sinar Matahari:', sunReaction),
            ],
          ),
        ),
      );
    });
  }

  Widget _featureRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppTheme.textLight),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(color: AppTheme.textNavy, fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
