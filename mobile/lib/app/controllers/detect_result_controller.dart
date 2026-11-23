import 'package:get/get.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/ai_service.dart';

/// Controller Halaman Hasil Deteksi Warna ("AI Color Detection Studio")
class DetectResultController extends GetxController {
  late DetectionResult detectionResult;
  String undertone = 'warm';

  final RxBool isProcessingStepsExpanded = true.obs;
  final RxBool isSegmentationStepsExpanded = true.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      detectionResult = args['detectionResult'] as DetectionResult;
      undertone = args['undertone']?.toString() ?? 'warm';
    }
  }

  void toggleProcessingSteps() {
    isProcessingStepsExpanded.value = !isProcessingStepsExpanded.value;
  }

  void toggleSegmentationSteps() {
    isSegmentationStepsExpanded.value = !isSegmentationStepsExpanded.value;
  }

  /// Menjalankan inferensi AI on-device dan lanjut ke Dashboard Rekomendasi
  Future<void> proceedToAiRecommendation() async {
    // Pastikan AIService sudah siap
    await AIService.init();

    // 1. Ekstrak 10 fitur
    final features = AIService.extractFeatures(
      undertone: undertone,
      red: detectionResult.rgb[0],
      green: detectionResult.rgb[1],
      blue: detectionResult.rgb[2],
      hue: detectionResult.hsv[0],
      saturation: detectionResult.hsv[1],
      value: detectionResult.hsv[2],
    );

    // 2. Prediksi Decision Tree & KNN
    final dtResult = AIService.predictDecisionTree(features);
    final knnResult = AIService.predictKNN(features);

    final isRecommended = (knnResult['label'] as int) == 1;

    // 3. Bangun 4 palet harmoni warna
    final palette = AIService.generatePalette(
      detectedName: detectionResult.name,
      detectedHex: detectionResult.hex,
      detectedHue: detectionResult.hsv[0],
      undertone: undertone,
      isRecommended: isRecommended,
    );

    // 4. Buka Halaman Rekomendasi AI
    Get.toNamed(
      Routes.AI_RECOMMENDATION,
      arguments: {
        'detectionResult': detectionResult,
        'undertone': undertone,
        'dtResult': dtResult,
        'knnResult': knnResult,
        'palette': palette,
        'isFromAnalysis': true, // Tandai bahwa ini dari alur pemindaian aktif (perlu disimpan ke Firestore)
      },
    );
  }
}
