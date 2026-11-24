import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart'; // FIX: untuk format tanggal lokal
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/routes/app_pages.dart';
import 'package:mobile/app/services/auth_service.dart';
import 'package:mobile/app/services/history_service.dart';
import 'package:mobile/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FIX: inisialisasi data locale agar DateFormat('...', 'id_ID') tidak error
  await initializeDateFormatting('id_ID', null);

  // Inisialisasi Firebase dengan DefaultFirebaseOptions
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('[Firebase] Inisialisasi Firebase berhasil.');
  } catch (e) {
    debugPrint('[Firebase] Catatan: $e');
  }

  // Inisialisasi SharedPreferences dan Dependency Injection Global GetX
  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);
  Get.put<AuthService>(AuthService(), permanent: true);
  Get.put<HistoryService>(HistoryService(), permanent: true);

  runApp(const ColorFitApp());
}

/// Root Widget Aplikasi ColorFit berbasis GetMaterialApp.
class ColorFitApp extends StatelessWidget {
  const ColorFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ColorFit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light, // Desain mockup: mode terang saja
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
      defaultTransition: Transition.cupertino,
    );
  }
}

/// Alias kompatibilitas pengujian bawaan
typedef MyApp = ColorFitApp;