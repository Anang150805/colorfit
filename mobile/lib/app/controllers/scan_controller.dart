import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/app/core/constants.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/vision_service.dart';

/// Controller untuk Halaman Pindai Pakaian (Camera Preview + Flash + Galeri + ROI)
class ScanController extends GetxController with WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();

  CameraController? cameraController;
  final RxBool isCameraInitialized = false.obs;
  final RxBool isFlashOn = false.obs;
  final RxBool isProcessing = false.obs;
  final RxString errorMessage = ''.obs;

  bool _isInitializing = false;
  String undertone = AppConstants.undertoneWarm;

  // Input Demografi untuk Model Estimasi Tinggi Badan (Dataset Terlatih)
  final RxString selectedGender = 'L'.obs; // 'L' = Laki-laki, 'P' = Perempuan
  final RxInt selectedAge = 21.obs;

  // State ROI Crop Interaktif (kotak yang dapat digeser dan disesuaikan)
  final Rx<Uint8List?> capturedBytesForRoi = Rx<Uint8List?>(null);
  String? capturedFileName;
  String capturedSource = 'Kamera';

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null && args.containsKey('undertone')) {
      undertone = args['undertone'].toString();
    }
    _loadSavedDemographics();
    initCamera();
  }

  void _loadSavedDemographics() {
    try {
      final prefs = Get.find<SharedPreferences>();
      final savedGender = prefs.getString('user_gender');
      final savedAge = prefs.getInt('user_age');
      if (savedGender == 'L' || savedGender == 'P') {
        selectedGender.value = savedGender!;
      }
      if (savedAge != null && savedAge >= 10 && savedAge <= 80) {
        selectedAge.value = savedAge;
      }
    } catch (_) {}
  }

  void setGender(String gender) {
    selectedGender.value = gender;
    try {
      Get.find<SharedPreferences>().setString('user_gender', gender);
    } catch (_) {}
  }

  void setAge(int age) {
    final clamped = age.clamp(10, 80);
    selectedAge.value = clamped;
    try {
      Get.find<SharedPreferences>().setInt('user_age', clamped);
    } catch (_) {}
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeCamera();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (cameraController != null && cameraController!.value.isInitialized) {
        _disposeCamera();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (Get.currentRoute == Routes.SCAN ||
          (cameraController == null && capturedBytesForRoi.value == null)) {
        initCamera();
      }
    }
  }

  Future<void> _disposeCamera() async {
    isCameraInitialized.value = false;
    isFlashOn.value = false;
    final oldController = cameraController;
    cameraController = null;
    await oldController?.dispose();
  }

  /// Inisialisasi Kamera dengan ResolutionPreset.high
  Future<void> initCamera() async {
    if (_isInitializing) return;
    _isInitializing = true;

    errorMessage.value = '';
    isCameraInitialized.value = false;

    try {
      await _disposeCamera();

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        errorMessage.value = 'Tidak ada sensor kamera yang terdeteksi pada perangkat ini.';
        return;
      }

      final backCam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final newController = CameraController(
        backCam,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await newController.initialize();
      cameraController = newController;
      isCameraInitialized.value = true;
    } on CameraException catch (e) {
      if (e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt' ||
          e.code == 'CameraAccessRestricted') {
        errorMessage.value = 'Izin kamera ditolak. Aktifkan izin kamera untuk ColorFit di Pengaturan HP, lalu tekan Coba Lagi.';
      } else {
        errorMessage.value = 'Gagal menyiapkan kamera: ${e.description ?? e.code}';
      }
    } catch (e) {
      errorMessage.value = 'Terjadi kesalahan kamera: $e';
    } finally {
      _isInitializing = false;
    }
  }

  /// Toggle Flash Torch
  Future<void> toggleFlash() async {
    if (cameraController == null || !cameraController!.value.isInitialized) return;
    try {
      if (isFlashOn.value) {
        await cameraController!.setFlashMode(FlashMode.off);
        isFlashOn.value = false;
      } else {
        await cameraController!.setFlashMode(FlashMode.torch);
        isFlashOn.value = true;
      }
    } catch (e) {
      debugPrint('[ScanController] Gagal ubah flash: $e');
    }
  }

  /// Ambil Foto Kamera (takePicture)
  Future<void> takePicture() async {
    if (cameraController == null || !cameraController!.value.isInitialized || isProcessing.value) return;

    try {
      final xFile = await cameraController!.takePicture();
      final bytes = await xFile.readAsBytes();

      capturedBytesForRoi.value = bytes;
      capturedFileName = xFile.name;
      capturedSource = 'Kamera';
    } catch (e) {
      Get.snackbar('Gagal Mengambil Foto', e.toString(), backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  /// Pilih dari Galeri
  Future<void> pickFromGallery() async {
    if (isProcessing.value) return;

    try {
      final xFile = await _picker.pickImage(source: ImageSource.gallery);
      if (xFile == null) {
        if (cameraController == null || !cameraController!.value.isInitialized) {
          await initCamera();
        }
        return;
      }

      final bytes = await xFile.readAsBytes();
      capturedBytesForRoi.value = bytes;
      capturedFileName = xFile.name;
      capturedSource = 'Galeri Perangkat';
    } catch (e) {
      Get.snackbar('Gagal Membuka Galeri', e.toString(), backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  /// Batalkan ROI dan kembali ke pratinjau kamera
  void cancelRoi() {
    capturedBytesForRoi.value = null;
    if (cameraController == null || !cameraController!.value.isInitialized) {
      initCamera();
    }
  }

  /// Proses gambar dengan gender & age pengguna untuk dataset tinggi badan
  Future<void> processImage({Rect? roi}) async {
    final bytes = capturedBytesForRoi.value;
    if (bytes == null) return;

    isProcessing.value = true;

    try {
      final DetectionResult result = await VisionService.processImage(
        imageBytes: bytes,
        fileName: capturedFileName ?? 'outfit.jpg',
        source: capturedSource,
        roiNormalized: roi,
        gender: selectedGender.value,
        age: selectedAge.value,
      );

      await _disposeCamera();
      capturedBytesForRoi.value = null;

      await Get.toNamed(
        Routes.DETECT_RESULT,
        arguments: {
          'detectionResult': result,
          'undertone': undertone,
        },
      );

      await initCamera();
    } catch (e) {
      Get.snackbar('Gagal Memproses Gambar', e.toString(), backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isProcessing.value = false;
    }
  }
}