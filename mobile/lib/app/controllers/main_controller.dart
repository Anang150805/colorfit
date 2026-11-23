import 'package:get/get.dart';
import 'package:mobile/app/controllers/history_controller.dart';
import 'package:mobile/app/controllers/home_controller.dart';
import 'package:mobile/app/routes/app_routes.dart';

/// Controller Dashboard Shell dengan 4 Tab Bottom Navigation.
class MainController extends GetxController {
  final RxInt currentTabIndex = 0.obs;

  void changeTab(int index) {
    if (index == 1) {
      // Tab 1 adalah tombol Analisis (tengah) yang memulai alur analisis
      // Sesuai alur: Pilih Undertone -> Scan -> Hasil Deteksi -> Rekomendasi AI
      Get.toNamed(Routes.UNDERTONE);
      return;
    }
    currentTabIndex.value = index;

    // Refresh data saat tab riwayat dipilih jika terdaftar
    if (index == 2 && Get.isRegistered<HistoryController>()) {
      Get.find<HistoryController>().refreshHistories();
    }
  }
}
