import 'dart:async';
import 'package:get/get.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/auth_service.dart';

/// Controller Halaman Splash Screen.
class SplashController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  final RxInt activeDotIndex = 0.obs;
  Timer? _dotTimer;

  @override
  void onInit() {
    super.onInit();
    // Animasi titik indikator
    _dotTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      activeDotIndex.value = (activeDotIndex.value + 1) % 3;
    });

    // Otomatis pindah halaman setelah ~1.5 detik
    Timer(const Duration(milliseconds: 1600), () {
      _checkAuthAndNavigate();
    });
  }

  void _checkAuthAndNavigate() {
    if (_authService.isLoggedIn) {
      Get.offAllNamed(Routes.MAIN);
    } else {
      Get.offAllNamed(Routes.LOGIN);
    }
  }

  @override
  void onClose() {
    _dotTimer?.cancel();
    super.onClose();
  }
}
