import 'package:get/get.dart';
import 'package:mobile/app/bindings/app_bindings.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/views/ai_recommendation_view.dart';
import 'package:mobile/app/views/detect_result_view.dart';
import 'package:mobile/app/views/forgot_password_view.dart';
import 'package:mobile/app/views/login_view.dart';
import 'package:mobile/app/views/main_view.dart';
import 'package:mobile/app/views/profile_view.dart';
import 'package:mobile/app/views/register_view.dart';
import 'package:mobile/app/views/scan_view.dart';
import 'package:mobile/app/views/splash_view.dart';
import 'package:mobile/app/views/undertone_view.dart';

/// Konfigurasi Rute dan Halaman Aplikasi ColorFit.
class AppPages {
  static const INITIAL = Routes.SPLASH;

  static final routes = [
    GetPage(
      name: Routes.SPLASH,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: Routes.LOGIN,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.REGISTER,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.FORGOT_PASSWORD,
      page: () => const ForgotPasswordView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.MAIN,
      page: () => const MainView(),
      binding: MainBinding(),
    ),
    GetPage(
      name: Routes.UNDERTONE,
      page: () => const UndertoneView(),
      binding: UndertoneBinding(),
    ),
    GetPage(
      name: Routes.PROFILE,
      page: () => const ProfileView(),
    ),
    // Alur Analisis CV & AI On-Device Lengkap
    GetPage(
      name: Routes.SCAN,
      page: () => const ScanView(),
      binding: ScanBinding(),
    ),
    GetPage(
      name: Routes.DETECT_RESULT,
      page: () => const DetectResultView(),
      binding: DetectResultBinding(),
    ),
    GetPage(
      name: Routes.AI_RECOMMENDATION,
      page: () => const AiRecommendationView(),
      binding: AiRecommendationBinding(),
    ),
  ];
}
