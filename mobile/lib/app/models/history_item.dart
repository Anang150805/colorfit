import 'package:cloud_firestore/cloud_firestore.dart';

/// Model Riwayat Analisis Pakaian yang tersimpan di Firestore dan lokal.
/// Struktur dokumen Firestore:
///   users/{uid}/histories/{id}
/// Catatan: Dokumen ringan (<1 MiB), tanpa menyimpan base64 gambar.
class HistoryItem {
  final String id;
  final String undertone;
  final DetectedColor detected;
  final AiResult? ai;
  final String? imageFileName; // Nama file foto lokal di history_images/
  final DateTime createdAt;

  HistoryItem({
    required this.id,
    required this.undertone,
    required this.detected,
    this.ai,
    this.imageFileName,
    required this.createdAt,
  });

  factory HistoryItem.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parsedDate = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      parsedDate = (map['createdAt'] as Timestamp).toDate();
    } else if (map['createdAt'] is String) {
      parsedDate = DateTime.tryParse(map['createdAt']) ?? DateTime.now();
    }

    DetectedColor detectedColor;
    if (map['detected'] is Map<String, dynamic>) {
      detectedColor = DetectedColor.fromMap(map['detected'] as Map<String, dynamic>);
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
    if (map['ai'] is Map<String, dynamic>) {
      aiResult = AiResult.fromMap(map['ai'] as Map<String, dynamic>);
    }

    return HistoryItem(
      id: docId,
      undertone: map['undertone']?.toString() ?? 'warm',
      detected: detectedColor,
      ai: aiResult,
      imageFileName: map['imageFileName']?.toString(),
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = true}) {
    return {
      'undertone': undertone,
      'detected': detected.toMap(),
      if (ai != null) 'ai': ai!.toMap(),
      'imageFileName': imageFileName,
      'createdAt': useServerTimestamp ? FieldValue.serverTimestamp() : createdAt.toIso8601String(),
    };
  }
}

/// Data detail warna yang terdeteksi dari Computer Vision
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

  factory DetectedColor.fromMap(Map<String, dynamic> map) {
    return DetectedColor(
      name: map['name']?.toString() ?? 'Warna Pakaian',
      hex: map['hex']?.toString() ?? '#FFFFFF',
      rgb: (map['rgb'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList() ?? [255, 255, 255],
      hsv: (map['hsv'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [0.0, 0.0, 100.0],
      lab: (map['lab'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [100.0, 0.0, 0.0],
      deltaE: (map['deltaE'] is num) ? (map['deltaE'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toMap() {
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

/// Hasil inferensi Machine Learning (Decision Tree + KNN)
class AiResult {
  final int dtLabel; // 0 = Tidak Cocok, 1 = Cocok
  final int knnLabel; // 0 = Tidak Cocok, 1 = Cocok
  final double knnScore1;
  final String recommendation; // Penjelasan ringkas
  final List<Map<String, dynamic>>? comboPalettes;

  AiResult({
    required this.dtLabel,
    required this.knnLabel,
    required this.knnScore1,
    required this.recommendation,
    this.comboPalettes,
  });

  bool get isRecommended => knnLabel == 1;

  factory AiResult.fromMap(Map<String, dynamic> map) {
    return AiResult(
      dtLabel: (map['dtLabel'] as num?)?.toInt() ?? 0,
      knnLabel: (map['knnLabel'] as num?)?.toInt() ?? 0,
      knnScore1: (map['knnScore1'] as num?)?.toDouble() ?? 0.0,
      recommendation: map['recommendation']?.toString() ?? '',
      comboPalettes: (map['comboPalettes'] as List<dynamic>?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dtLabel': dtLabel,
      'knnLabel': knnLabel,
      'knnScore1': knnScore1,
      'recommendation': recommendation,
      if (comboPalettes != null) 'comboPalettes': comboPalettes,
    };
  }
}
