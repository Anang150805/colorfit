import 'package:get/get.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/history_service.dart';

/// Controller Halaman Riwayat Pemindaian.
class HistoryController extends GetxController {
  final HistoryService _historyService = Get.find<HistoryService>();

  final RxString selectedFilter = 'Semua'.obs; // 'Semua', 'warm', 'cool', 'neutral'

  List<HistoryItem> get allHistories => _historyService.histories;

  List<HistoryItem> get filteredHistories {
    final filter = selectedFilter.value.toLowerCase();
    if (filter == 'semua') {
      return allHistories;
    }
    return allHistories.where((h) => h.undertone.toLowerCase() == filter).toList();
  }

  @override
  void onInit() {
    super.onInit();
    // FIX: benar-benar berlangganan ke Firestore (sebelumnya stream tidak di-listen)
    _historyService.startListening();
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
  }

  void refreshHistories() {
    _historyService.startListening();
  }

  Future<void> deleteHistory(HistoryItem item) async {
    await _historyService.deleteHistory(item);
  }
}