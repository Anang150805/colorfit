import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

/// Service Machine Learning On-Device (Decision Tree & KNN).
/// Memuat model JSON dan dataset CSV sekali saat inisialisasi.
class AIService {
  static Map<String, dynamic>? _dtModel;
  static Map<String, dynamic>? _knnModel;
  static List<Map<String, dynamic>>? _datasetOutfits;
  static List<Map<String, dynamic>>? _testResults;
  static Map<String, dynamic>? _metadata;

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
    final dtStr = await rootBundle.loadString(
      'assets/models/decision_tree_model.json',
    );
    _dtModel = jsonDecode(dtStr);

    // 2. KNN JSON
    final knnStr = await rootBundle.loadString('assets/models/knn_model.json');
    _knnModel = jsonDecode(knnStr);

    // 3. Dataset Outfits CSV (untuk kandidat rekomendasi palet)
    final csvStr = await rootBundle.loadString(
      'assets/data/dataset_outfit_labeled.csv',
    );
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

    // 4. Muat metadata hasil training 80:20
    final metadataStr = await rootBundle.loadString(
      'assets/models/metadata.json',
    );
    _metadata = Map<String, dynamic>.from(jsonDecode(metadataStr));

    // 5. Muat 51 data testing dengan label aktual
    final testStr = await rootBundle.loadString(
      'assets/models/test_results.json',
    );
    final decodedTests = jsonDecode(testStr) as List;

    _testResults = decodedTests
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Evaluasi dihitung dari prediksi aktual kedua model terhadap test set.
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
      value, // skala 0-100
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
    final mean = List<double>.from(
      (_knnModel!['scaler']['mean'] as List).map((e) => (e as num).toDouble()),
    );
    final scale = List<double>.from(
      (_knnModel!['scaler']['scale'] as List).map((e) => (e as num).toDouble()),
    );

    // Standarisasi fitur masukan
    final xScaled = <double>[];
    for (int i = 0; i < features.length; i++) {
      // FIX: hindari pembagian dengan nol jika scale = 0
      final s = scale[i] == 0.0 ? 1.0 : scale[i];
      xScaled.add((features[i] - mean[i]) / s);
    }

    final trainingVectors = _knnModel!['training_vectors'] as List;
    final trainingLabels = List<int>.from(
      (_knnModel!['training_labels'] as List).map((e) => (e as num).toInt()),
    );
    final trainingMeta = (_knnModel!['training_meta'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    // Hitung jarak Euclidean ke seluruh vektor latih
    final distances = <Map<String, dynamic>>[];
    for (int i = 0; i < trainingVectors.length; i++) {
      final tVec = (trainingVectors[i] as List)
          .map((e) => (e as num).toDouble())
          .toList();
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
    distances.sort(
      (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
    );
    final neighbors = distances.take(k).toList();

    // Voting
    int finalLabel = 0;
    double score0 = 0.0;
    double score1 = 0.0;

    final hasZeroDist = neighbors.any((n) => (n['distance'] as double) == 0.0);
    if (hasZeroDist) {
      final zeroNeigh = neighbors.firstWhere(
        (n) => (n['distance'] as double) == 0.0,
      );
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

  /// Membuat minimal 10 warna rekomendasi berdasarkan undertone
  /// dan seluruh warna outfit yang berhasil dideteksi.
  static List<Map<String, dynamic>> generatePalette({
    required String detectedName,
    required String detectedHex,
    required double detectedHue,
    required String undertone,
    required bool isRecommended,
    List<Map<String, dynamic>> outfitColors = const [],
  }) {
    if (_datasetOutfits == null) return [];

    final tone = undertone.trim().toLowerCase();

    final allCandidates = _datasetOutfits!.where((row) {
      return row['undertone']?.toString().toLowerCase() == tone &&
          row['label_final']?.toString() == '1';
    }).toList();

    // Utamakan warna soft/muted. Kandidat dengan saturasi sangat tinggi
    // (umumnya neon) tidak dimasukkan ke palet.
    final candidates = allCandidates.where((row) {
      final hex = (row['hex_code'] ?? '').toString();
      final hsv = _hexToHsv(hex);
      final saturation = hsv[1];
      final value = hsv[2];
      return saturation <= 0.78 && value >= 0.22 && value <= 0.97;
    }).toList();

    // Gunakan seluruh warna outfit sebagai referensi harmoni.
    final referenceHues = <double>[detectedHue];

    for (final item in outfitColors) {
      final hue = (item['hue'] as num?)?.toDouble();
      if (hue != null && hue.isFinite) {
        referenceHues.add(hue);
      }
    }

    // Hapus hue duplikat.
    final uniqueHues = referenceHues.toSet().toList();

    // Skor kandidat berdasarkan rata-rata jarak hue
    // terhadap semua warna outfit yang terdeteksi.
    final ranked = candidates.map((row) {
      final hue = double.tryParse(row['hue']?.toString() ?? '') ?? 0.0;

      final averageDistance =
          uniqueHues
              .map((reference) => _hueDiff(hue, reference))
              .fold<double>(0.0, (sum, value) => sum + value) /
          uniqueHues.length;

      return {'row': row, 'score': averageDistance};
    }).toList();

    ranked.sort(
      (a, b) => (a['score'] as double).compareTo(b['score'] as double),
    );

    final result = <Map<String, dynamic>>[];

    // Warna outfit asli tetap menjadi warna utama.
    result.add({
      'role': 'Outfit Base',
      'name': detectedName,
      'hex': detectedHex,
      'note': isRecommended
          ? 'Warna outfit terdeteksi direkomendasikan'
          : 'Warna asli outfit sebagai acuan kombinasi',
    });

    final usedHex = <String>{detectedHex.toUpperCase()};

    // Tambahkan minimal 9 warna rekomendasi berbeda.
    for (final entry in ranked) {
      final row = entry['row'] as Map<String, dynamic>;
      final hex = (row['hex_code'] ?? '').toString().toUpperCase();

      if (hex.isEmpty || !usedHex.add(hex)) continue;

      result.add({
        'role': 'Harmony ${result.length}',
        'name': row['color'] ?? 'Warna',
        'hex': hex,
        'note': 'Rekomendasi untuk undertone $tone',
      });

      if (result.length >= 10) break;
    }

    return result;
  }

  static Map<String, dynamic>? _findClosestByHue(
    List<Map<String, dynamic>> list,
    double targetHue,
  ) {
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

  static List<double> _hexToHsv(String input) {
    var hex = input.replaceAll('#', '').trim();
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length != 6) return [0.0, 0.0, 1.0];

    final r = int.tryParse(hex.substring(0, 2), radix: 16);
    final g = int.tryParse(hex.substring(2, 4), radix: 16);
    final b = int.tryParse(hex.substring(4, 6), radix: 16);
    if (r == null || g == null || b == null) return [0.0, 0.0, 1.0];

    final rn = r / 255.0;
    final gn = g / 255.0;
    final bn = b / 255.0;
    final maxValue = max(rn, max(gn, bn));
    final minValue = min(rn, min(gn, bn));
    final delta = maxValue - minValue;

    double hue = 0.0;
    if (delta != 0) {
      if (maxValue == rn) {
        hue = 60.0 * (((gn - bn) / delta) % 6);
      } else if (maxValue == gn) {
        hue = 60.0 * (((bn - rn) / delta) + 2);
      } else {
        hue = 60.0 * (((rn - gn) / delta) + 4);
      }
    }
    if (hue < 0) hue += 360.0;

    final saturation = maxValue == 0 ? 0.0 : delta / maxValue;
    return [hue, saturation, maxValue];
  }

  static double _hueDiff(double h1, double h2) {
    final d = (h1 - h2).abs() % 360.0;
    return d > 180.0 ? 360.0 - d : d;
  }

  /// Evaluasi lokal menggunakan sampel testing terdekat dengan input.
  /// Kedua model diuji pada sampel yang sama.
  /// Confusion matrix: [[TN, FP], [FN, TP]].
  static List<Map<String, dynamic>> evaluateModelsForInput(
    List<double> inputFeatures, {
    int sampleCount = 10,
  }) {
    if (_testResults == null || _testResults!.isEmpty) return [];
    if (_knnModel == null) return [];

    final mean = List<double>.from(
      (_knnModel!['scaler']['mean'] as List).map((e) => (e as num).toDouble()),
    );

    final scale = List<double>.from(
      (_knnModel!['scaler']['scale'] as List).map((e) => (e as num).toDouble()),
    );

    // Standarisasi input agar fitur RGB, HSV, dan undertone
    // memiliki skala perbandingan yang konsisten.
    final normalizedInput = <double>[];

    for (int i = 0; i < inputFeatures.length; i++) {
      final s = scale[i] == 0.0 ? 1.0 : scale[i];
      normalizedInput.add((inputFeatures[i] - mean[i]) / s);
    }

    // Cari sampel testing yang paling dekat dengan input.
    final rankedSamples = <Map<String, dynamic>>[];

    for (final sample in _testResults!) {
      final features = (sample['features'] as List)
          .map((e) => (e as num).toDouble())
          .toList();

      double sumSq = 0.0;

      for (int i = 0; i < normalizedInput.length; i++) {
        final s = scale[i] == 0.0 ? 1.0 : scale[i];
        final normalizedTest = (features[i] - mean[i]) / s;
        final diff = normalizedInput[i] - normalizedTest;
        sumSq += diff * diff;
      }

      rankedSamples.add({'sample': sample, 'distance': sqrt(sumSq)});
    }

    rankedSamples.sort(
      (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
    );

    final selectedSamples = rankedSamples
        .take(sampleCount.clamp(1, _testResults!.length))
        .toList();

    final results = <Map<String, dynamic>>[];

    for (final modelName in ['Decision Tree', 'KNN']) {
      int tn = 0, fp = 0, fn = 0, tp = 0;

      for (final entry in selectedSamples) {
        final sample = entry['sample'] as Map<String, dynamic>;

        final features = (sample['features'] as List)
            .map((e) => (e as num).toDouble())
            .toList();

        final actual = (sample['actual'] as num).toInt();

        final predicted = modelName == 'Decision Tree'
            ? predictDecisionTree(features)['label'] as int
            : predictKNN(features)['label'] as int;

        if (actual == 0 && predicted == 0) {
          tn++;
        } else if (actual == 0 && predicted == 1) {
          fp++;
        } else if (actual == 1 && predicted == 0) {
          fn++;
        } else {
          tp++;
        }
      }

      final total = tn + fp + fn + tp;
      final accuracy = total > 0 ? (tn + tp) / total : 0.0;
      final precision = tp + fp > 0 ? tp / (tp + fp) : 0.0;
      final recall = tp + fn > 0 ? tp / (tp + fn) : 0.0;
      final f1 = precision + recall > 0
          ? 2 * precision * recall / (precision + recall)
          : 0.0;

      results.add({
        'model': modelName,
        'accuracy': accuracy,
        'precision': precision,
        'recall': recall,
        'f1': f1,
        'confusion_matrix': [
          [tn, fp],
          [fn, tp],
        ],
        'sample_count': total,
        'evaluation_scope': 'Local testing - nearest samples',
      });
    }

    return results;
  }

  /// Memilih model terbaik dari evaluasi lokal data testing.
  static String bestModelForInput(List<double> inputFeatures) {
    final results = evaluateModelsForInput(inputFeatures);

    if (results.isEmpty) return 'KNN';

    results.sort((a, b) {
      int compare = (b['f1'] as double).compareTo(a['f1'] as double);
      if (compare != 0) return compare;

      compare = (b['accuracy'] as double).compareTo(a['accuracy'] as double);
      if (compare != 0) return compare;

      return (b['recall'] as double).compareTo(a['recall'] as double);
    });

    return results.first['model'] as String;
  }

  /// Evaluasi kedua model menggunakan seluruh data testing berlabel aktual.
  /// Confusion matrix: [[TN, FP], [FN, TP]].
  static List<Map<String, dynamic>> evaluateModelsOnTestSet() {
    if (_testResults == null || _testResults!.isEmpty) return [];

    final results = <Map<String, dynamic>>[];

    for (final modelName in ['Decision Tree', 'KNN']) {
      int tn = 0, fp = 0, fn = 0, tp = 0;

      for (final sample in _testResults!) {
        final features = (sample['features'] as List)
            .map((e) => (e as num).toDouble())
            .toList();

        final actual = (sample['actual'] as num).toInt();

        // Jalankan inferensi menggunakan model yang sedang dimuat.
        final predicted = modelName == 'Decision Tree'
            ? (predictDecisionTree(features)['label'] as int)
            : (predictKNN(features)['label'] as int);

        if (actual == 0 && predicted == 0) {
          tn++;
        } else if (actual == 0 && predicted == 1) {
          fp++;
        } else if (actual == 1 && predicted == 0) {
          fn++;
        } else {
          tp++;
        }
      }

      final total = tn + fp + fn + tp;
      final accuracy = total > 0 ? (tn + tp) / total : 0.0;
      final precision = tp + fp > 0 ? tp / (tp + fp) : 0.0;
      final recall = tp + fn > 0 ? tp / (tp + fn) : 0.0;
      final f1 = precision + recall > 0
          ? 2 * precision * recall / (precision + recall)
          : 0.0;

      results.add({
        'model': modelName,
        'accuracy': accuracy,
        'precision': precision,
        'recall': recall,
        'f1': f1,
        'confusion_matrix': [
          [tn, fp],
          [fn, tp],
        ],
        'sample_count': total,
      });
    }

    return results;
  }

  /// Model terbaik dipilih berdasarkan F1, Accuracy, kemudian Recall.
  static String get bestModel {
    final results = evaluateModelsOnTestSet();
    if (results.isEmpty) return 'KNN';

    results.sort((a, b) {
      int compare = (b['f1'] as double).compareTo(a['f1'] as double);
      if (compare != 0) return compare;

      compare = (b['accuracy'] as double).compareTo(a['accuracy'] as double);
      if (compare != 0) return compare;

      return (b['recall'] as double).compareTo(a['recall'] as double);
    });

    return results.first['model'] as String;
  }

  static List<Map<String, dynamic>> get modelComparisons =>
      evaluateModelsOnTestSet();

  static Map<String, dynamic>? get evaluationMetadata => _metadata;

  static int get testingSampleCount => _testResults?.length ?? 0;
}
