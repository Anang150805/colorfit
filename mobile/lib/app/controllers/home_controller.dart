import 'package:get/get.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/auth_service.dart';
import 'package:mobile/app/services/history_service.dart';

/// Controller Halaman Beranda.
class HomeController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final HistoryService _historyService = Get.find<HistoryService>();

  String get userName => _authService.userDisplayName;
  String get userUndertone => _authService.userUndertone;

  List<HistoryItem> get latestHistories => _historyService.histories;
  HistoryItem? get lastHistory => latestHistories.isNotEmpty ? latestHistories.first : null;

  @override
  void onInit() {
    super.onInit();
    // Dengarkan stream riwayat
    _historyService.streamHistories();
  }
}
