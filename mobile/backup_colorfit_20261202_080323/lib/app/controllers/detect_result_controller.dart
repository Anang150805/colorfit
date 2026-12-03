import 'package:get/get.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/ai_service.dart';

/// Controller Halaman Hasil Analisis Outfit ("AI Color Detection Studio / Hasil Analisis Outfit")
class DetectResultController extends GetxController {
  late DetectionResult detectionResult;
  String undertone = 'warm';

  // State Accordion / Collapse Section
  final RxBool isImageProcessingExpanded = true.obs;
  final RxBool isImageSegmentationExpanded = true.obs;
  final RxBool isMaskDiagnosticExpanded = true.obs;
  final RxBool isYoloPoseExpanded = true.obs;

  // Tab Item yang aktif pada Diagnostik Mask & Pixel (misal: 'Topi', 'Outer', 'Baju', 'Celana', 'Sepatu')
  final RxString selectedDiagnosticItem = 'Topi'.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      detectionResult = args['detectionResult'] as DetectionResult;
      undertone = args['undertone']?.toString() ?? 'warm';
      if (detectionResult.detectedItems.isNotEmpty) {
        selectedDiagnosticItem.value = detectionResult.detectedItems.first.item;
      }
    }
  }

  void selectDiagnosticItem(String itemName) {
    selectedDiagnosticItem.value = itemName;
  }

  void toggleImageProcessing() {
    isImageProcessingExpanded.value = !isImageProcessingExpanded.value;
  }

  void toggleImageSegmentation() {
    isImageSegmentationExpanded.value = !isImageSegmentationExpanded.value;
  }

  void toggleMaskDiagnostic() {
    isMaskDiagnosticExpanded.value = !isMaskDiagnosticExpanded.value;
  }

  void toggleYoloPose() {
    isYoloPoseExpanded.value = !isYoloPoseExpanded.value;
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

    
    // 3. Evaluasi kedua model menggunakan 10 data testing terdekat.
    final modelComparisons =
        AIService.evaluateModelsForInput(features);

    // 4. Tentukan model terbaik berdasarkan evaluasi lokal.
    final bestModel = AIService.bestModelForInput(features);

    // 5. Ambil hasil prediksi model terbaik.
    final selectedResult =
        bestModel == 'KNN' ? knnResult : dtResult;

    final isRecommended =
        (selectedResult['label'] as int) == 1;

    // 6. Bangun palet berdasarkan model terbaik.
    final palette = AIService.generatePalette(
      detectedName: detectionResult.name,
      detectedHex: detectionResult.hex,
      detectedHue: detectionResult.hsv[0],
      undertone: undertone,
      isRecommended: isRecommended,
      outfitColors: detectionResult.detectedItems.map((item) =>
          <String, dynamic>{
            'name': item.colorName,
            'hex': item.hex,
            'hue': item.hsv.isNotEmpty ? item.hsv[0] : 0.0,
            'item': item.item,
          }).toList(),
    );

    // 4. Buka Halaman Rekomendasi AI
    Get.toNamed(
      Routes.AI_RECOMMENDATION,
      arguments: {
        'detectionResult': detectionResult,
        'undertone': undertone,
        'dtResult': dtResult,
        'knnResult': knnResult,
        'modelComparisons': modelComparisons,
        'bestModel': bestModel,
        'selectedResult': selectedResult,
        'palette': palette,
        'isFromAnalysis': true,
      },
    );
  }
}
