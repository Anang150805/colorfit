import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/ai_service.dart';
import 'package:mobile/app/services/history_service.dart';

class AiRecommendationController extends GetxController {
  final HistoryService _historyService = Get.find<HistoryService>();

  late String undertone;
  late String colorName;
  late String colorHex;
  late List<int> rgb;
  late List<double> hsv;
  late List<double> lab;
  late double deltaE;
  Uint8List? originalImageBytes;
  DetectionResult? detectionResult;
  VisionSummaryData? savedVisionSummary;

  final Rx<JsonMap> dtResult = Rx<JsonMap>({});
  final Rx<JsonMap> knnResult = Rx<JsonMap>({});
  final Rx<JsonMap> selectedResult = Rx<JsonMap>({});
  final RxString bestModel = 'KNN'.obs;
  final RxList<JsonMap> palette = RxList<JsonMap>([]);
  final RxList<JsonMap> modelComparisons = RxList<JsonMap>([]);
  final RxString localImagePath = ''.obs;

  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSaved = false.obs;
  final RxString saveErrorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as JsonMap? ?? {};

    if (args.containsKey('historyItem')) {
      final HistoryItem item = args['historyItem'];
      undertone = item.undertone;
      colorName = item.detected.name;
      colorHex = item.detected.hex;
      rgb = item.detected.rgb;
      hsv = item.detected.hsv;
      lab = item.detected.lab;
      deltaE = item.detected.deltaE;
      savedVisionSummary = item.visionSummary;
      isSaved.value = true;

      if (item.imageFileName != null) {
        _historyService.getLocalImagePath(item.imageFileName).then((path) {
          if (path != null) localImagePath.value = path;
        });
      }

      _recomputeAI();
    } else if (args.containsKey('detectionResult')) {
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

      dtResult.value = _safeMap(args['dtResult']);
      knnResult.value = _safeMap(args['knnResult']);
      modelComparisons.assignAll(AIService.evaluateModelsOnTestSet());
      bestModel.value = AIService.bestModel;
      selectedResult.value =
          bestModel.value == 'KNN' ? knnResult.value : dtResult.value;

      palette.assignAll(_safePaletteList(args['palette']));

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

      if (args['isFromAnalysis'] == true && !isSaved.value) {
        _saveToHistory(dr);
      }
    } else {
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

  List<JsonMap> get _outfitColors {
    if (detectionResult != null && detectionResult!.detectedItems.isNotEmpty) {
      return detectionResult!.detectedItems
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

    if (savedVisionSummary != null && savedVisionSummary!.items.isNotEmpty) {
      return savedVisionSummary!.items
          .map(
            (item) => <String, dynamic>{
              'name': item.colorName,
              'hex': item.hex,
              'hue': hsv.isNotEmpty ? hsv[0] : 0.0,
              'item': item.item,
            },
          )
          .toList();
    }

    return [];
  }

  static JsonMap _safeMap(dynamic raw) {
    if (raw is JsonMap) return raw;
    if (raw is Map) return JsonMap.from(raw);
    return <String, dynamic>{};
  }

  static List<JsonMap> _safePaletteList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List<JsonMap>) return raw;
    if (raw is List) {
      return raw.whereType().map((e) => JsonMap.from(e)).toList();
    }
    return [];
  }

  void _applyBestModel() {
    modelComparisons.assignAll(AIService.evaluateModelsOnTestSet());
    bestModel.value = AIService.bestModel;
    selectedResult.value =
        bestModel.value == 'KNN' ? knnResult.value : dtResult.value;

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

  Future<void> _saveToHistory(DetectionResult dr) async {
    isSaving.value = true;
    saveErrorMessage.value = '';
    try {
      String? savedFileName;
      final bytesToSave = dr.annotatedImageBytes.isNotEmpty
          ? dr.annotatedImageBytes
          : originalImageBytes;
      if (bytesToSave != null && bytesToSave.isNotEmpty) {
        savedFileName = await _historyService.saveLocalImage(bytesToSave);
      }

      final aiObj = AiResult(
        dtLabel: (dtResult.value['label'] as int?) ?? 0,
        knnLabel: (knnResult.value['label'] as int?) ?? 0,
        knnScore1: (knnResult.value['score1'] as num?)?.toDouble() ?? 0.0,
        recommendation: ((selectedResult.value['label'] as int?) == 1)
            ? 'Direkomendasikan'
            : 'Tidak direkomendasikan',
        comboPalettes: List<JsonMap>.from(palette),
      );

      final visionObj = VisionSummaryData(
        items: dr.detectedItems
            .map(
              (it) => SavedDetectedItem(
                item: it.item,
                colorName: it.colorName,
                hex: it.hex,
                confidence: it.confidence,
              ),
            )
            .toList(),
        estimatedHeightCm: dr.estimatedHeightCm,
        poseVisibleCount: dr.poseResult.visibleCount,
        poseTotalCount: dr.poseResult.totalCount,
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
        visionSummary: visionObj,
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
    if (detectionResult != null) {
      _saveToHistory(detectionResult!);
    } else if (originalImageBytes != null) {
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