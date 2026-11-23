import 'dart:math';
import 'package:flutter/services.dart';
import 'package:mobile/app/models/detection_result.dart';

/// Service untuk memuat dan mencocokkan warna ke color_reference.csv
class ColorMatchingService {
  static List<ColorReference>? _colorReferences;

  /// Memuat color_reference.csv (84 warna unik)
  static Future<List<ColorReference>> getReferences() async {
    if (_colorReferences != null) return _colorReferences!;
    final csvString = await rootBundle.loadString('assets/data/color_reference.csv');
    final lines = csvString.split('\n').where((l) => l.trim().isNotEmpty).toList();
    // Baris pertama adalah header
    _colorReferences = lines.skip(1).map((l) => ColorReference.fromCsvLine(l)).toList();
    return _colorReferences!;
  }

  /// Menghitung jarak Delta E (CIE76) di ruang CIELAB
  static double deltaE76(double l1, double a1, double b1, double l2, double a2, double b2) {
    final dl = l1 - l2;
    final da = a1 - a2;
    final db = b1 - b2;
    return sqrt(dl * dl + da * da + db * db);
  }

  /// Mencocokkan nilai CIELAB ke color_reference.csv terdekat
  static Future<Map<String, dynamic>> matchColor(double l, double a, double b) async {
    final refs = await getReferences();
    double minDeltaE = double.infinity;
    ColorReference bestMatch = refs.first;

    for (final ref in refs) {
      final dE = deltaE76(l, a, b, ref.l, ref.a, ref.b);
      if (dE < minDeltaE) {
        minDeltaE = dE;
        bestMatch = ref;
      }
    }

    return {
      'reference': bestMatch,
      'deltaE': minDeltaE,
    };
  }
}
