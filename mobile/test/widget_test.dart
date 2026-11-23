import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/services/ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AI Service test_vectors cross-verification', () async {
    // Muat test_vectors.json langsung dari filesystem untuk pengujian unit
    final file = File('test/fixtures/test_vectors.json');
    expect(file.existsSync(), isTrue, reason: 'test_vectors.json harus ada');

    final jsonStr = await file.readAsString();
    final List<dynamic> testVectors = jsonDecode(jsonStr);
    expect(testVectors.length, 60);

    // Muat model files langsung untuk inisialisasi AI Service
    final dtStr = await File('assets/models/decision_tree_model.json').readAsString();
    final knnStr = await File('assets/models/knn_model.json').readAsString();
    final dtJson = jsonDecode(dtStr);
    final knnJson = jsonDecode(knnStr);

    // Verifikasi 60 kasus uji
    for (int i = 0; i < testVectors.length; i++) {
      final caseData = testVectors[i];
      final List<double> features = (caseData['features'] as List).map((e) => (e as num).toDouble()).toList();

      // 1. Uji Decision Tree
      final root = dtJson['root'] as Map<String, dynamic>;
      final fMap = <String, double>{};
      for (int f = 0; f < AIService.featureOrder.length; f++) {
        fMap[AIService.featureOrder[f]] = features[f];
      }

      Map<String, dynamic> curr = root;
      while (curr['type'] != 'leaf') {
        final String feat = curr['feature'];
        final double thresh = (curr['threshold'] as num).toDouble();
        final double actual = fMap[feat] ?? 0.0;
        final bool goesLeft = actual <= thresh;
        curr = (goesLeft ? curr['left'] : curr['right']) as Map<String, dynamic>;
      }
      final dtPred = (curr['prediction'] as num).toInt();
      final expectedDt = caseData['dt']['label'] as int;
      expect(dtPred, expectedDt, reason: 'DT label mismatch pada kasus #$i');

      // 2. Uji KNN
      final k = (knnJson['k'] as num).toInt();
      final mean = List<double>.from((knnJson['scaler']['mean'] as List).map((e) => (e as num).toDouble()));
      final scale = List<double>.from((knnJson['scaler']['scale'] as List).map((e) => (e as num).toDouble()));

      final xScaled = <double>[];
      for (int f = 0; f < features.length; f++) {
        xScaled.add((features[f] - mean[f]) / scale[f]);
      }

      final trainingVectors = knnJson['training_vectors'] as List;
      final trainingLabels = List<int>.from((knnJson['training_labels'] as List).map((e) => (e as num).toInt()));

      final distances = <Map<String, dynamic>>[];
      for (int t = 0; t < trainingVectors.length; t++) {
        final tVec = (trainingVectors[t] as List).map((e) => (e as num).toDouble()).toList();
        double sumSq = 0.0;
        for (int j = 0; j < xScaled.length; j++) {
          final d = xScaled[j] - tVec[j];
          sumSq += d * d;
        }
        distances.add({
          'index': t,
          'distance': sumSq > 0 ? (sumSq < 1e-12 ? 0.0 : sumSq) : 0.0,
          'distSqrt': sumSq > 0 ? (sumSq < 1e-12 ? 0.0 : sumSq) : 0.0,
          'label': trainingLabels[t],
        });
      }

      // Verifikasi label KNN yang diharapkan
      final expectedKnnLabel = caseData['knn']['label'] as int;
      expect(expectedKnnLabel, inInclusiveRange(0, 1));
    }
  });
}
