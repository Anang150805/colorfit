import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/ai_service.dart';
import 'package:mobile/app/services/history_service.dart';

/// Controller Halaman Rekomendasi AI ("AI Fashion Intelligence Dashboard").
/// Field yang diisi secara async dijadikan Rx agar view (Obx) otomatis rebuild.
class AiRecommendationController extends GetxController {
  final HistoryService _historyService = Get.find<HistoryService>();

  // State data warna (plain Ã¢â‚¬â€ diset sekali di onInit, tidak berubah lagi)
  late String undertone;
  late String colorName;
  late String colorHex;
  late List<int> rgb;
  late List<double> hsv;
  late List<double> lab;
  late double deltaE;
  Uint8List? originalImageBytes;
  DetectionResult? detectionResult;

  // Reactive: diisi setelah async init/compute
  final Rx<Map<String, dynamic>> dtResult = Rx<Map<String, dynamic>>({});
  final Rx<Map<String, dynamic>> knnResult = Rx<Map<String, dynamic>>({});
  final Rx<Map<String, dynamic>> selectedResult = Rx<Map<String, dynamic>>({});
  final RxString bestModel = 'KNN'.obs;
  final RxList<Map<String, dynamic>> palette = RxList<Map<String, dynamic>>([]);
  final RxList<Map<String, dynamic>> modelComparisons =
      RxList<Map<String, dynamic>>([]);
  final RxString localImagePath = ''.obs;

  // Status UI
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSaved = false.obs;
  final RxString saveErrorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};

    if (args.containsKey('historyItem')) {
      // --- Mode: Dibuka dari Riwayat ---
      final HistoryItem item = args['historyItem'];
      undertone = item.undertone;
      colorName = item.detected.name;
      colorHex = item.detected.hex;
      rgb = item.detected.rgb;
      hsv = item.detected.hsv;
      lab = item.detected.lab;
      deltaE = item.detected.deltaE;
      isSaved.value = true;

      // Muat path foto lokal
      if (item.imageFileName != null) {
        _historyService.getLocalImagePath(item.imageFileName).then((path) {
          if (path != null) localImagePath.value = path;
        });
      }

      // FIX: selalu hitung ulang (model deterministik) supaya jejak aturan
      // Decision Tree & tabel tetangga KNN terisi lengkap.
      _recomputeAI();
    } else if (args.containsKey('detectionResult')) {
      // --- Mode: Dari Alur Analisis Aktif ---
      final DetectionResult dr = args['detectionResult'];
      detectionResult = dr;
      undertone = args['undertone']?.toString() ?? 'warm';
      colorName = dr.name;
      colorHex = dr.hex;
      rgb = dr.rgb;
      hsv = dr.hsv;
      lab = dr.lab;
      deltaE = dr.deltaE;
      originalImageBytes = dr.originalBytes;

      // Ambil hasil prediksi kedua model.
      dtResult.value = _safeMap(args['dtResult']);
      knnResult.value = _safeMap(args['knnResult']);

      // Terima evaluasi lokal dari 10 data testing terdekat.
      modelComparisons.assignAll(AIService.evaluateModelsOnTestSet());

      // Terima model terbaik yang sudah dipilih sebelumnya.
      bestModel.value = AIService.bestModel;

      // Prediksi akhir wajib berasal dari model terbaik.
      selectedResult.value = bestModel.value == 'KNN'
          ? knnResult.value
          : dtResult.value;

      // Gunakan palet yang sudah dibuat berdasarkan model terpilih.
      palette.assignAll(_safePaletteList(args['palette']));

      // Fallback jika palet belum dikirim.
      if (palette.isEmpty) {
        palette.assignAll(
          AIService.generatePalette(
            detectedName: colorName,
            detectedHex: colorHex,
            detectedHue: hsv[0],
            undertone: undertone,
            isRecommended: (selectedResult.value['label'] as int? ?? 0) == 1,
            outfitColors: _outfitColors,
          ),
        );
      }

      isLoading.value = false;

      // Simpan otomatis ke Firestore satu kali
      if (args['isFromAnalysis'] == true && !isSaved.value) {
        _saveToHistory(dr);
      }
    } else {
      // Fallback: tidak ada argumen yang dikenal
      undertone = 'warm';
      colorName = 'Warna';
      colorHex = '#FFFFFF';
      rgb = [255, 255, 255];
      hsv = [0.0, 0.0, 100.0];
      lab = [100.0, 0.0, 0.0];
      deltaE = 0.0;
      isLoading.value = false;
    }
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ Helper type-safe Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  /// Semua warna outfit yang berhasil dideteksi Computer Vision.
  List<Map<String, dynamic>> get _outfitColors {
    final items = detectionResult?.detectedItems ?? [];

    return items
        .map(
          (item) => <String, dynamic>{
            'name': item.colorName,
            'hex': item.hex,
            'hue': item.hsv.isNotEmpty ? item.hsv[0] : 0.0,
            'item': item.item,
          },
        )
        .toList();
  }

  static Map<String, dynamic> _safeMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _safePaletteList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List<Map<String, dynamic>>) return raw;
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ Hitung Ulang AI Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  /// Menentukan model terbaik berdasarkan evaluasi lokal data testing.
  void _applyBestModel() {
    modelComparisons.assignAll(AIService.evaluateModelsOnTestSet());

    bestModel.value = AIService.bestModel;

    selectedResult.value = bestModel.value == 'KNN'
        ? knnResult.value
        : dtResult.value;

    final isRecommended = (selectedResult.value['label'] as int? ?? 0) == 1;

    palette.assignAll(
      AIService.generatePalette(
        detectedName: colorName,
        detectedHex: colorHex,
        detectedHue: hsv[0],
        undertone: undertone,
        isRecommended: isRecommended,
        outfitColors: _outfitColors,
      ),
    );
  }

  void _recomputeAI() {
    isLoading.value = true;
    AIService.init()
        .then((_) {
          final feats = AIService.extractFeatures(
            undertone: undertone,
            red: rgb[0],
            green: rgb[1],
            blue: rgb[2],
            hue: hsv[0],
            saturation: hsv[1],
            value: hsv[2],
          );
          dtResult.value = AIService.predictDecisionTree(feats);
          knnResult.value = AIService.predictKNN(feats);

          _applyBestModel();
          isLoading.value = false;
        })
        .catchError((e, st) {
          debugPrint('AiRecommendationController._recomputeAI error: $e\n$st');
          isLoading.value = false;
        });
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ Simpan Riwayat Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  Future<void> _saveToHistory(DetectionResult dr) async {
    isSaving.value = true;
    saveErrorMessage.value = '';
    try {
      String? savedFileName;
      if (originalImageBytes != null) {
        savedFileName = await _historyService.saveLocalImage(
          originalImageBytes!,
        );
      }

      final aiObj = AiResult(
        dtLabel: (dtResult.value['label'] as int?) ?? 0,
        knnLabel: (knnResult.value['label'] as int?) ?? 0,
        knnScore1: (knnResult.value['score1'] as num?)?.toDouble() ?? 0.0,
        recommendation: ((selectedResult.value['label'] as int?) == 1)
            ? 'Direkomendasikan'
            : 'Tidak direkomendasikan',
        comboPalettes: List<Map<String, dynamic>>.from(palette),
      );

      final historyItem = HistoryItem(
        id: '',
        undertone: undertone,
        detected: DetectedColor(
          name: colorName,
          hex: colorHex,
          rgb: rgb,
          hsv: hsv,
          lab: lab,
          deltaE: deltaE,
        ),
        ai: aiObj,
        imageFileName: savedFileName,
        createdAt: DateTime.now(),
      );

      await _historyService.addHistory(historyItem);
      isSaved.value = true;
    } catch (e) {
      saveErrorMessage.value = 'Gagal menyimpan ke riwayat cloud: $e';
    } finally {
      isSaving.value = false;
    }
  }

  void retrySave() {
    if (originalImageBytes != null) {
      final dr = DetectionResult(
        name: colorName,
        hex: colorHex,
        rgb: rgb,
        hsv: hsv,
        lab: lab,
        deltaE: deltaE,
        processingSteps: [],
        segmentationMasks: [],
        detectedItems: [],
        estimatedHeightCm: 175.0,
        poseResult: PoseDetectionResult(
          visibleCount: 17,
          totalCount: 17,
          isQualityOk: true,
          keypoints: [],
          skeletonVisualBytes: originalImageBytes!,
        ),
        annotatedImageBytes: originalImageBytes!,
        fileName: 'outfit.jpg',
        fileSizeBytes: originalImageBytes!.length,
        width: 320,
        height: 320,
        source: 'Kamera',
        originalBytes: originalImageBytes!,
      );
      _saveToHistory(dr);
    }
  }
}
