import 'package:get/get.dart';
import 'package:mobile/app/core/constants.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/auth_service.dart';

/// Controller Halaman Pemilihan Undertone.
class UndertoneController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  final RxString selectedUndertone = AppConstants.undertoneWarm.obs;

  @override
  void onInit() {
    super.onInit();
    // Inisialisasi dari profil user aktif
    selectedUndertone.value = _authService.userUndertone;
  }

  void selectUndertone(String undertone) {
    selectedUndertone.value = undertone;
  }

  /// Simpan pilihan dan lanjutkan ke alur Scan
  Future<void> saveAndProceed() async {
    await _authService.updateUndertone(selectedUndertone.value);
    // Lanjut ke Scan Kamera (tahap alur berikutnya)
    Get.toNamed(Routes.SCAN, arguments: {'undertone': selectedUndertone.value});
  }
}
