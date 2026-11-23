import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/ai_service.dart';
import 'package:mobile/app/services/history_service.dart';

/// Controller Halaman Rekomendasi AI ("AI Fashion Intelligence Dashboard").
/// Semua field data dijadikan Rx agar view otomatis rebuild setelah async selesai.
class AiRecommendationController extends GetxController {
  final HistoryService _historyService = Get.find<HistoryService>();

  // State data warna (plain — diset sekali di onInit, tidak berubah lagi)
  late String undertone;
  late String colorName;
  late String colorHex;
  late List<int> rgb;
  late List<double> hsv;
  late List<double> lab;
  late double deltaE;
  Uint8List? originalImageBytes;

  // Reactive: diisi setelah async init/compute
  final Rx<Map<String, dynamic>> dtResult = Rx<Map<String, dynamic>>({});
  final Rx<Map<String, dynamic>> knnResult = Rx<Map<String, dynamic>>({});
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

      // Ambil hasil AI dari data tersimpan; jika tidak ada, hitung ulang
      final ai = item.ai;
      if (ai != null) {
        dtResult.value = {
          'label': ai.dtLabel,
          'classCounts': [0, 0],
          'path': <Map<String, dynamic>>[],
        };
        knnResult.value = {
          'label': ai.knnLabel,
          'score0': 0.0,
          'score1': ai.knnScore1,
          'neighbors': <Map<String, dynamic>>[],
        };
        palette.assignAll(_safePaletteList(ai.comboPalettes));
        // Muat metrik model (memerlukan init AIService)
        AIService.init().then((_) {
          modelComparisons.assignAll(AIService.modelComparisons);
          isLoading.value = false;
        });
      } else {
        _recomputeAI();
      }
    } else if (args.containsKey('detectionResult')) {
      // --- Mode: Dari Alur Analisis Aktif ---
      final DetectionResult dr = args['detectionResult'];
      undertone = args['undertone']?.toString() ?? 'warm';
      colorName = dr.name;
      colorHex = dr.hex;
      rgb = dr.rgb;
      hsv = dr.hsv;
      lab = dr.lab;
      deltaE = dr.deltaE;
      originalImageBytes = dr.originalBytes;

      // Ambil hasil yang sudah dihitung di DetectResultController
      dtResult.value = _safeMap(args['dtResult']);
      knnResult.value = _safeMap(args['knnResult']);
      palette.assignAll(_safePaletteList(args['palette']));
      modelComparisons.assignAll(AIService.modelComparisons);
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

  // ─────────────────────────── Helper type-safe ───────────────────────────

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

  // ────────────────────────── Hitung Ulang AI ─────────────────────────────

  void _recomputeAI() {
    isLoading.value = true;
    AIService.init().then((_) {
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
      final isRec = (knnResult.value['label'] as int?) == 1;
      palette.assignAll(AIService.generatePalette(
        detectedName: colorName,
        detectedHex: colorHex,
        detectedHue: hsv[0],
        undertone: undertone,
        isRecommended: isRec,
      ));
      modelComparisons.assignAll(AIService.modelComparisons);
      isLoading.value = false;
    }).catchError((e) {
      debugPrint('AiRecommendationController._recomputeAI error: $e');
      isLoading.value = false;
    });
  }

  // ─────────────────────────── Simpan Riwayat ─────────────────────────────

  Future<void> _saveToHistory(DetectionResult dr) async {
    isSaving.value = true;
    saveErrorMessage.value = '';
    try {
      String? savedFileName;
      if (originalImageBytes != null) {
        savedFileName = await _historyService.saveLocalImage(originalImageBytes!);
      }

      final aiObj = AiResult(
        dtLabel: (dtResult.value['label'] as int?) ?? 0,
        knnLabel: (knnResult.value['label'] as int?) ?? 0,
        knnScore1: (knnResult.value['score1'] as num?)?.toDouble() ?? 0.0,
        recommendation:
            ((knnResult.value['label'] as int?) == 1)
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
        segmentationSteps: [],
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
