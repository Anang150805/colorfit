import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

/// Service Machine Learning On-Device (Decision Tree & KNN).
/// Memuat model JSON dan dataset CSV sekali saat inisialisasi.
class AIService {
  static Map<String, dynamic>? _dtModel;
  static Map<String, dynamic>? _knnModel;
  static List<Map<String, dynamic>>? _datasetOutfits;
  static List<Map<String, dynamic>>? _modelComparisons;

  /// Urutan fitur WAJIB konsisten
  static const List<String> featureOrder = [
    'undertone_cool',
    'undertone_neutral',
    'undertone_warm',
    'red',
    'green',
    'blue',
    'hue_sin',
    'hue_cos',
    'saturation',
    'value',
  ];

  /// Memuat seluruh artefak model ke memori
  static Future<void> init() async {
    if (_dtModel != null && _knnModel != null) return;

    // 1. Decision Tree JSON
    final dtStr = await rootBundle.loadString('assets/models/decision_tree_model.json');
    _dtModel = jsonDecode(dtStr);

    // 2. KNN JSON
    final knnStr = await rootBundle.loadString('assets/models/knn_model.json');
    _knnModel = jsonDecode(knnStr);

    // 3. Dataset Outfits CSV (untuk kandidat rekomendasi palet)
    final csvStr = await rootBundle.loadString('assets/data/dataset_outfit_labeled.csv');
    final lines = csvStr.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final header = lines.first.split(',').map((c) => c.trim()).toList();
    _datasetOutfits = [];
    for (final l in lines.skip(1)) {
      final parts = l.split(',');
      if (parts.length < header.length) continue;
      final map = <String, dynamic>{};
      for (int i = 0; i < header.length; i++) {
        map[header[i]] = parts[i].trim();
      }
      _datasetOutfits!.add(map);
    }

    // 4. Perbandingan Model CSV
    final compStr = await rootBundle.loadString('assets/models/perbandingan_model.csv');
    final compLines = compStr.split('\n').where((l) => l.trim().isNotEmpty).toList();
    _modelComparisons = [];
    for (final l in compLines.skip(1)) {
      final parts = l.split(',');
      if (parts.length >= 5) {
        _modelComparisons!.add({
          'model': parts[0].trim(),
          'accuracy': double.tryParse(parts[1].trim()) ?? 0.0,
          'precision': double.tryParse(parts[2].trim()) ?? 0.0,
          'recall': double.tryParse(parts[3].trim()) ?? 0.0,
          'f1': double.tryParse(parts[4].trim()) ?? 0.0,
        });
      }
    }
  }

  /// Ekstraksi 10 fitur sesuai urutan standar
  static List<double> extractFeatures({
    required String undertone,
    required int red,
    required int green,
    required int blue,
    required double hue,
    required double saturation,
    required double value,
  }) {
    final u = undertone.trim().toLowerCase();
    final uCool = (u == 'cool') ? 1.0 : 0.0;
    final uNeutral = (u == 'neutral') ? 1.0 : 0.0;
    final uWarm = (u == 'warm') ? 1.0 : 0.0;

    final hueRad = (hue * pi) / 180.0;
    final hueSin = sin(hueRad);
    final hueCos = cos(hueRad);

    return [
      uCool,
      uNeutral,
      uWarm,
      red.toDouble(),
      green.toDouble(),
      blue.toDouble(),
      hueSin,
      hueCos,
      saturation, // skala 0-100
      value,      // skala 0-100
    ];
  }

  /// 1. Inferensi Decision Tree dengan Jejak Aturan (Rule Path)
  static Map<String, dynamic> predictDecisionTree(List<double> features) {
    if (_dtModel == null) throw Exception('Model Decision Tree belum dimuat.');
    final root = _dtModel!['root'] as Map<String, dynamic>;
    final fMap = <String, double>{};
    for (int i = 0; i < featureOrder.length; i++) {
      fMap[featureOrder[i]] = features[i];
    }

    final path = <Map<String, dynamic>>[];
    Map<String, dynamic> curr = root;

    while (curr['type'] != 'leaf') {
      final String feat = curr['feature'];
      final double thresh = (curr['threshold'] as num).toDouble();
      final double actual = fMap[feat] ?? 0.0;
      final bool goesLeft = actual <= thresh;

      path.add({
        'feature': feat,
        'threshold': thresh,
        'value': actual,
        'goes': goesLeft ? 'left' : 'right',
      });

      curr = (goesLeft ? curr['left'] : curr['right']) as Map<String, dynamic>;
    }

    return {
      'label': (curr['prediction'] as num).toInt(),
      // FIX: class_counts bisa berisi double (mis. 12.0), jadi dikonversi aman ke int
      'classCounts': ((curr['class_counts'] as List?) ?? [0, 0])
          .map((e) => (e as num).toInt())
          .toList(),
      'path': path,
    };
  }

  /// 2. Inferensi KNN (Scaling, Euclidean Distance, Weighted Voting, 5 Neighbors)
  static Map<String, dynamic> predictKNN(List<double> features) {
    if (_knnModel == null) throw Exception('Model KNN belum dimuat.');
    final k = (_knnModel!['k'] as num).toInt();
    final mean = List<double>.from((_knnModel!['scaler']['mean'] as List).map((e) => (e as num).toDouble()));
    final scale = List<double>.from((_knnModel!['scaler']['scale'] as List).map((e) => (e as num).toDouble()));

    // Standarisasi fitur masukan
    final xScaled = <double>[];
    for (int i = 0; i < features.length; i++) {
      // FIX: hindari pembagian dengan nol jika scale = 0
      final s = scale[i] == 0.0 ? 1.0 : scale[i];
      xScaled.add((features[i] - mean[i]) / s);
    }

    final trainingVectors = _knnModel!['training_vectors'] as List;
    final trainingLabels = List<int>.from((_knnModel!['training_labels'] as List).map((e) => (e as num).toInt()));
    final trainingMeta = (_knnModel!['training_meta'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

    // Hitung jarak Euclidean ke seluruh vektor latih
    final distances = <Map<String, dynamic>>[];
    for (int i = 0; i < trainingVectors.length; i++) {
      final tVec = (trainingVectors[i] as List).map((e) => (e as num).toDouble()).toList();
      double sumSq = 0.0;
      for (int j = 0; j < xScaled.length; j++) {
        final d = xScaled[j] - tVec[j];
        sumSq += d * d;
      }
      final dist = sqrt(sumSq);
      distances.add({
        'index': i,
        'distance': dist,
        'label': trainingLabels[i],
        'meta': trainingMeta[i],
      });
    }

    // Urutkan jarak terkecil
    distances.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));
    final neighbors = distances.take(k).toList();

    // Voting
    int finalLabel = 0;
    double score0 = 0.0;
    double score1 = 0.0;

    final hasZeroDist = neighbors.any((n) => (n['distance'] as double) == 0.0);
    if (hasZeroDist) {
      final zeroNeigh = neighbors.firstWhere((n) => (n['distance'] as double) == 0.0);
      finalLabel = zeroNeigh['label'] as int;
      score0 = finalLabel == 0 ? 1.0 : 0.0;
      score1 = finalLabel == 1 ? 1.0 : 0.0;
    } else {
      double w0 = 0.0;
      double w1 = 0.0;
      for (final n in neighbors) {
        final d = n['distance'] as double;
        final w = 1.0 / d;
        if (n['label'] == 0) {
          w0 += w;
        } else {
          w1 += w;
        }
      }
      final totalW = w0 + w1;
      score0 = totalW > 0 ? (w0 / totalW) : 0.0;
      score1 = totalW > 0 ? (w1 / totalW) : 0.0;
      finalLabel = w1 > w0 ? 1 : 0;
    }

    final topNeighbors = neighbors.map((n) {
      final meta = n['meta'] as Map<String, dynamic>;
      return {
        'name': meta['color'] ?? 'Warna',
        'hex': meta['hex'] ?? '#888888',
        'undertone': meta['undertone'] ?? 'warm',
        'distance': (n['distance'] as double),
        'label': (n['label'] as int),
      };
    }).toList();

    return {
      'label': finalLabel,
      'score0': score0,
      'score1': score1,
      'neighbors': topNeighbors,
    };
  }

  /// 3. Membangun Palet Rekomendasi Harmoni Warna
  static List<Map<String, dynamic>> generatePalette({
    required String detectedName,
    required String detectedHex,
    required double detectedHue,
    required String undertone,
    required bool isRecommended,
  }) {
    if (_datasetOutfits == null) return [];

    // Filter kandidat dataset sesuai undertone dan label_final = 1 (Direkomendasikan)
    final candidates = _datasetOutfits!.where((row) {
      return (row['undertone']?.toString().toLowerCase() == undertone.toLowerCase()) &&
             (row['label_final']?.toString() == '1');
    }).toList();

    final palette = <Map<String, dynamic>>[];

    // 1. Main Color
    if (isRecommended) {
      palette.add({
        'role': 'Main',
        'name': detectedName,
        'hex': detectedHex,
        'note': 'Warna pakaian Anda terdeteksi sangat cocok',
      });
    } else {
      // Cari kandidat terdekat selisih Hue
      Map<String, dynamic>? closest = _findClosestByHue(candidates, detectedHue);
      if (closest != null) {
        palette.add({
          'role': 'Main',
          'name': closest['color'] ?? detectedName,
          'hex': closest['hex_code'] ?? detectedHex,
          'note': 'Alternatif terdekat yang cocok',
        });
      } else {
        palette.add({
          'role': 'Main',
          'name': detectedName,
          'hex': detectedHex,
          'note': 'Warna pakaian dasar',
        });
      }
    }

    // 2. Secondary Color (Selisih Hue <= 30 derajat)
    final secondary = _findCandidateInHueRange(candidates, detectedHue, minDiff: 5, maxDiff: 35);
    if (secondary != null) {
      palette.add({
        'role': 'Secondary',
        'name': secondary['color'],
        'hex': secondary['hex_code'],
        'note': 'Warna analogus selaras',
      });
    }

    // 3. Neutral Color (Saturation rendah < 25%)
    // FIX: tidak lagi crash jika kandidat kosong
    final neutralPool = candidates
        .where((c) =>
            (double.tryParse(c['saturation']?.toString() ?? '100') ?? 100) < 25)
        .toList();
    final Map<String, dynamic>? neutralCand = neutralPool.isNotEmpty
        ? neutralPool.first
        : (candidates.isNotEmpty ? candidates.first : null);
    if (neutralCand != null) {
      palette.add({
        'role': 'Neutral',
        'name': neutralCand['color'],
        'hex': neutralCand['hex_code'],
        'note': 'Penyeimbang tampilan',
      });
    }

    // 4. Accent Color (Selisih Hue 140 - 220 derajat / Komplementer)
    final accent = _findCandidateInHueRange(candidates, detectedHue, minDiff: 140, maxDiff: 220);
    if (accent != null) {
      palette.add({
        'role': 'Accent',
        'name': accent['color'],
        'hex': accent['hex_code'],
        'note': 'Kontras elegan memikat',
      });
    }

    return palette;
  }

  static Map<String, dynamic>? _findClosestByHue(List<Map<String, dynamic>> list, double targetHue) {
    if (list.isEmpty) return null;
    Map<String, dynamic>? best;
    double minDiff = double.infinity;
    for (final item in list) {
      final h = double.tryParse(item['hue']?.toString() ?? '0') ?? 0.0;
      final diff = _hueDiff(h, targetHue);
      if (diff < minDiff) {
        minDiff = diff;
        best = item;
      }
    }
    return best;
  }

  static Map<String, dynamic>? _findCandidateInHueRange(
    List<Map<String, dynamic>> list,
    double targetHue, {
    required double minDiff,
    required double maxDiff,
  }) {
    for (final item in list) {
      final h = double.tryParse(item['hue']?.toString() ?? '0') ?? 0.0;
      final diff = _hueDiff(h, targetHue);
      if (diff >= minDiff && diff <= maxDiff) {
        return item;
      }
    }
    return null;
  }

  static double _hueDiff(double h1, double h2) {
    final d = (h1 - h2).abs() % 360.0;
    return d > 180.0 ? 360.0 - d : d;
  }

  static List<Map<String, dynamic>> get modelComparisons => _modelComparisons ?? [];
}