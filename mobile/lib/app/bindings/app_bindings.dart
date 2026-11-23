import 'package:get/get.dart';
import 'package:mobile/app/controllers/ai_recommendation_controller.dart';
import 'package:mobile/app/controllers/auth_controller.dart';
import 'package:mobile/app/controllers/detect_result_controller.dart';
import 'package:mobile/app/controllers/history_controller.dart';
import 'package:mobile/app/controllers/home_controller.dart';
import 'package:mobile/app/controllers/main_controller.dart';
import 'package:mobile/app/controllers/profile_controller.dart';
import 'package:mobile/app/controllers/scan_controller.dart';
import 'package:mobile/app/controllers/splash_controller.dart';
import 'package:mobile/app/controllers/undertone_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashController>(() => SplashController());
  }
}

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(() => AuthController());
  }
}

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MainController>(() => MainController());
    Get.lazyPut<HomeController>(() => HomeController());
    Get.lazyPut<HistoryController>(() => HistoryController());
    Get.lazyPut<ProfileController>(() => ProfileController());
  }
}

class UndertoneBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<UndertoneController>(() => UndertoneController());
  }
}

class ScanBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ScanController>(() => ScanController());
  }
}

class DetectResultBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DetectResultController>(() => DetectResultController());
  }
}

class AiRecommendationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AiRecommendationController>(() => AiRecommendationController());
  }
}
