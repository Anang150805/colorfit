import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/auth_service.dart';

/// Controller Autentikasi (Login, Registrasi, Lupa Password).
class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  // Text Controllers
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // State Reaktif
  final RxBool isPasswordVisible = false.obs;
  final RxBool isConfirmVisible = false.obs;
  final RxString errorMessage = ''.obs;

  bool get isLoading => _authService.isLoading.value;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void toggleConfirmVisibility() {
    isConfirmVisible.value = !isConfirmVisible.value;
  }

  /// Eksekusi Login
  Future<void> login() async {
    errorMessage.value = '';
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty) {
      errorMessage.value = 'Silakan masukkan alamat email Anda.';
      return;
    }
    if (!GetUtils.isEmail(email)) {
      errorMessage.value = 'Format alamat email tidak valid.';
      return;
    }
    if (password.isEmpty) {
      errorMessage.value = 'Silakan masukkan kata sandi.';
      return;
    }

    try {
      await _authService.login(email: email, password: password);
      Get.offAllNamed(Routes.MAIN);
    } catch (e) {
      errorMessage.value = e.toString();
    }
  }

  /// Eksekusi Registrasi
  /// Setelah berhasil, arahkan ke halaman Login (bukan Beranda).
  Future<void> register() async {
    errorMessage.value = '';
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmPasswordController.text;

    if (name.isEmpty) {
      errorMessage.value = 'Nama lengkap wajib diisi.';
      return;
    }
    if (email.isEmpty) {
      errorMessage.value = 'Alamat email wajib diisi.';
      return;
    }
    if (!GetUtils.isEmail(email)) {
      errorMessage.value = 'Format alamat email tidak valid.';
      return;
    }
    if (password.length < 6) {
      errorMessage.value = 'Kata sandi minimal 6 karakter.';
      return;
    }
    if (password != confirm) {
      errorMessage.value = 'Konfirmasi kata sandi tidak cocok.';
      return;
    }

    try {
      await _authService.register(name: name, email: email, password: password);

      // Bersihkan isi form (controller TIDAK di-dispose karena dipakai
      // bersama halaman Login)
      nameController.clear();
      passwordController.clear();
      confirmPasswordController.clear();

      Get.offAllNamed(Routes.LOGIN);
      Get.snackbar(
        'Pendaftaran Berhasil',
        'Akun Anda sudah dibuat. Silakan masuk dengan email dan kata sandi tadi.',
        backgroundColor: const Color(0xFF2E7D32),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      errorMessage.value = e.toString();
    }
  }

  /// Eksekusi Lupa Password
  Future<void> sendResetEmail() async {
    errorMessage.value = '';
    final email = emailController.text.trim();

    if (email.isEmpty) {
      errorMessage.value = 'Masukkan alamat email Anda untuk reset kata sandi.';
      return;
    }
    if (!GetUtils.isEmail(email)) {
      errorMessage.value = 'Format alamat email tidak valid.';
      return;
    }

    try {
      await _authService.sendPasswordReset(email);
      Get.back();
      Get.snackbar(
        'Email Terkirim',
        'Tautan reset kata sandi telah dikirim ke $email. Silakan periksa kotak masuk/spam Anda.',
        backgroundColor: const Color(0xFF2E7D32),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = e.toString();
    }
  }

  // FIX: sengaja TIDAK memanggil dispose() pada TextEditingController.
  // Controller ini dipakai bersama halaman Register & Login; saat Register
  // dibuang (offAllNamed), dispose di sini membuat Login error
  // "TextEditingController was used after being disposed".
}