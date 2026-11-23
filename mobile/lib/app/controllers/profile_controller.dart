import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/auth_service.dart';
import 'package:mobile/app/services/history_service.dart';

/// Controller Halaman Profil Pengguna.
class ProfileController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final HistoryService _historyService = Get.find<HistoryService>();

  String get name => _authService.userDisplayName;
  String get email => _authService.userProfile.value?.email ?? _authService.firebaseUser.value?.email ?? '-';
  String get undertone => _authService.userUndertone;
  int get analysisCount => _historyService.histories.length;

  /// Keluar dari akun
  Future<void> logout() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ColorFit?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            onPressed: () => Get.back(result: true),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      Get.offAllNamed(Routes.LOGIN);
    }
  }

  /// Hapus seluruh riwayat
  Future<void> clearAllHistory() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Hapus Semua Riwayat?'),
        content: const Text('Seluruh data riwayat analisis dan foto lokal akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            onPressed: () => Get.back(result: true),
            child: const Text('Hapus Semua', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _historyService.clearAllHistories();
      Get.snackbar(
        'Berhasil',
        'Semua riwayat pemindaian telah dibersihkan.',
        backgroundColor: const Color(0xFF2E7D32),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
