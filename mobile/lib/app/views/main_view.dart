import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/main_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/views/history_view.dart';
import 'package:mobile/app/views/home_view.dart';
import 'package:mobile/app/views/profile_view.dart';

/// Shell View dengan Bottom Navigation Bar 4 Tab sesuai Mockup:
/// 1. Beranda
/// 2. Analisis (Tombol tengah menonjol yang memulai alur analisis)
/// 3. Riwayat
/// 4. Profil
class MainView extends GetView<MainController> {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const HomeView(),
      const SizedBox.shrink(), // Placeholder untuk tombol aksi tengah Analisis
      const HistoryView(),
      const ProfileView(),
    ];

    return Scaffold(
      body: Obx(() => pages[controller.currentTabIndex.value]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryGradientStart.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Obx(() {
              final activeIdx = controller.currentTabIndex.value;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _navItem(0, Icons.home_rounded, Icons.home_outlined, 'Beranda', activeIdx == 0),
                  _navCenterAction('Analisis'),
                  _navItem(2, Icons.history_rounded, Icons.history_outlined, 'Riwayat', activeIdx == 2),
                  _navItem(3, Icons.person_rounded, Icons.person_outline_rounded, 'Profil', activeIdx == 3),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData activeIcon, IconData inactiveIcon, String label, bool isActive) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => controller.changeTab(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive ? AppTheme.primaryGradientStart : AppTheme.textLight,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppTheme.primaryGradientStart : AppTheme.textLight,
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navCenterAction(String label) {
    return GestureDetector(
      onTap: () => controller.changeTab(1),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryGradientStart.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
            SizedBox(width: 6),
            Text(
              'Analisis',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
