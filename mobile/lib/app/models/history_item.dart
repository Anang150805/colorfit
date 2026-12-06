import 'package:cloud_firestore/cloud_firestore.dart';

typedef JsonMap = Map<String, dynamic>;

class HistoryItem {
  final String id;
  final String undertone;
  final DetectedColor detected;
  final AiResult? ai;
  final VisionSummaryData? visionSummary;
  final String? imageFileName;
  final DateTime createdAt;

  HistoryItem({
    required this.id,
    required this.undertone,
    required this.detected,
    this.ai,
    this.visionSummary,
    this.imageFileName,
    required this.createdAt,
  });

  factory HistoryItem.fromMap(JsonMap map, String docId) {
    DateTime parsedDate = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      parsedDate = (map['createdAt'] as Timestamp).toDate();
    } else if (map['createdAt'] is String) {
      parsedDate = DateTime.tryParse(map['createdAt']) ?? DateTime.now();
    }

    DetectedColor detectedColor;
    if (map['detected'] is Map) {
      detectedColor = DetectedColor.fromMap(JsonMap.from(map['detected'] as Map));
    } else {
      detectedColor = DetectedColor(
        name: 'Warna Pakaian',
        hex: '#8E5BC9',
        rgb: [142, 91, 201],
        hsv: [268.0, 54.7, 78.8],
        lab: [50.0, 30.0, -40.0],
      );
    }

    AiResult? aiResult;
    if (map['ai'] is Map) {
      aiResult = AiResult.fromMap(JsonMap.from(map['ai'] as Map));
    }

    VisionSummaryData? visionData;
    if (map['visionSummary'] is Map) {
      visionData = VisionSummaryData.fromMap(JsonMap.from(map['visionSummary'] as Map));
    }

    return HistoryItem(
      id: docId,
      undertone: map['undertone']?.toString() ?? 'warm',
      detected: detectedColor,
      ai: aiResult,
      visionSummary: visionData,
      imageFileName: map['imageFileName']?.toString(),
      createdAt: parsedDate,
    );
  }

  JsonMap toMap({bool useServerTimestamp = true}) {
    return {
      'undertone': undertone,
      'detected': detected.toMap(),
      if (ai != null) 'ai': ai!.toMap(),
      if (visionSummary != null) 'visionSummary': visionSummary!.toMap(),
      'imageFileName': imageFileName,
      'createdAt': useServerTimestamp ? FieldValue.serverTimestamp() : createdAt.toIso8601String(),
    };
  }
}

class VisionSummaryData {
  final List<SavedDetectedItem> items;
  final double estimatedHeightCm;
  final int poseVisibleCount;
  final int poseTotalCount;

  VisionSummaryData({
    required this.items,
    required this.estimatedHeightCm,
    required this.poseVisibleCount,
    required this.poseTotalCount,
  });

  factory VisionSummaryData.fromMap(JsonMap map) {
    final rawItems = (map['items'] as List<dynamic>?) ?? [];
    return VisionSummaryData(
      items: rawItems
          .whereType()
          .map((e) => SavedDetectedItem.fromMap(JsonMap.from(e)))
          .toList(),
      estimatedHeightCm: (map['estimatedHeightCm'] as num?)?.toDouble() ?? 0.0,
      poseVisibleCount: (map['poseVisibleCount'] as num?)?.toInt() ?? 0,
      poseTotalCount: (map['poseTotalCount'] as num?)?.toInt() ?? 17,
    );
  }

  JsonMap toMap() {
    return {
      'items': items.map((e) => e.toMap()).toList(),
      'estimatedHeightCm': estimatedHeightCm,
      'poseVisibleCount': poseVisibleCount,
      'poseTotalCount': poseTotalCount,
    };
  }
}

class SavedDetectedItem {
  final String item;
  final String colorName;
  final String hex;
  final double confidence;

  SavedDetectedItem({
    required this.item,
    required this.colorName,
    required this.hex,
    required this.confidence,
  });

  factory SavedDetectedItem.fromMap(JsonMap map) {
    return SavedDetectedItem(
      item: map['item']?.toString() ?? 'Item',
      colorName: map['colorName']?.toString() ?? 'Warna',
      hex: map['hex']?.toString() ?? '#FFFFFF',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }

  JsonMap toMap() {
    return {
      'item': item,
      'colorName': colorName,
      'hex': hex,
      'confidence': confidence,
    };
  }
}

class DetectedColor {
  final String name;
  final String hex;
  final List<int> rgb;
  final List<double> hsv;
  final List<double> lab;
  final double deltaE;

  DetectedColor({
    required this.name,
    required this.hex,
    required this.rgb,
    required this.hsv,
    required this.lab,
    this.deltaE = 0.0,
  });

  factory DetectedColor.fromMap(JsonMap map) {
    return DetectedColor(
      name: map['name']?.toString() ?? 'Warna Pakaian',
      hex: map['hex']?.toString() ?? '#FFFFFF',
      rgb: (map['rgb'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList() ?? [255, 255, 255],
      hsv: (map['hsv'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [0.0, 0.0, 100.0],
      lab: (map['lab'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [100.0, 0.0, 0.0],
      deltaE: (map['deltaE'] is num) ? (map['deltaE'] as num).toDouble() : 0.0,
    );
  }

  JsonMap toMap() {
    return {
      'name': name,
      'hex': hex,
      'rgb': rgb,
      'hsv': hsv,
      'lab': lab,
      'deltaE': deltaE,
    };
  }
}

class AiResult {
  final int dtLabel;
  final int knnLabel;
  final double knnScore1;
  final String recommendation;
  final List<JsonMap>? comboPalettes;

  AiResult({
    required this.dtLabel,
    required this.knnLabel,
    required this.knnScore1,
    required this.recommendation,
    this.comboPalettes,
  });

  bool get isRecommended => knnLabel == 1;

  factory AiResult.fromMap(JsonMap map) {
    return AiResult(
      dtLabel: (map['dtLabel'] as num?)?.toInt() ?? 0,
      knnLabel: (map['knnLabel'] as num?)?.toInt() ?? 0,
      knnScore1: (map['knnScore1'] as num?)?.toDouble() ?? 0.0,
      recommendation: map['recommendation']?.toString() ?? '',
      comboPalettes: (map['comboPalettes'] as List<dynamic>?)
          ?.map((e) => JsonMap.from(e as Map))
          .toList(),
    );
  }

  JsonMap toMap() {
    return {
      'dtLabel': dtLabel,
      'knnLabel': knnLabel,
      'knnScore1': knnScore1,
      'recommendation': recommendation,
      if (comboPalettes != null) 'comboPalettes': comboPalettes,
    };
  }
}