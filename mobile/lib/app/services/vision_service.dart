import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/services/color_matching_service.dart';

/// Ambang batas maksimum Delta E CIE76 untuk dinyatakan cocok
const double kMaxDeltaE = 25.0;

/// Service Computer Vision On-Device (Dart Murni, dijalankan di Isolate via compute).
class VisionService {
  /// Entry point utama untuk pemrosesan citra on-device
  static Future<DetectionResult> processImage({
    required Uint8List imageBytes,
    required String fileName,
    required String source,
    Rect? roiNormalized, // Normalisasi 0.0 - 1.0 (opsional)
  }) async {
    final stopwatch = Stopwatch()..start();

    // Jalankan seluruh pemrosesan berat di isolate
    final Map<String, dynamic> rawResult = await compute(_isolatePipeline, {
      'imageBytes': imageBytes,
      'fileName': fileName,
      'source': source,
      'roi': roiNormalized != null
          ? [roiNormalized.left, roiNormalized.top, roiNormalized.width, roiNormalized.height]
          : null,
    });

    // Cocokkan warna ke color_reference.csv di main isolate (karena butuh rootBundle)
    final lab = List<double>.from(rawResult['lab']);
    final match = await ColorMatchingService.matchColor(lab[0], lab[1], lab[2]);
    final ColorReference ref = match['reference'];
    final double deltaE = match['deltaE'];

    stopwatch.stop();
    debugPrint('[VisionService] Total proses CV selesai dalam: ${stopwatch.elapsedMilliseconds} ms');

    return DetectionResult(
      name: ref.name,
      hex: ref.hex,
      rgb: [ref.red, ref.green, ref.blue],
      hsv: [ref.hue, ref.saturation, ref.value],
      lab: [ref.l, ref.a, ref.b],
      deltaE: deltaE,
      processingSteps: (rawResult['processingSteps'] as List).map((s) => StepThumbnail(
        label: s['label'],
        pngBytes: s['bytes'],
      )).toList(),
      segmentationSteps: (rawResult['segmentationSteps'] as List).map((s) => StepThumbnail(
        label: s['label'],
        pngBytes: s['bytes'],
      )).toList(),
      fileName: fileName,
      fileSizeBytes: imageBytes.length,
      width: rawResult['origWidth'],
      height: rawResult['origHeight'],
      source: source,
      originalBytes: imageBytes,
    );
  }

  // ===========================================================================
  // ISOLATE PIPELINE FUNCTION
  // ===========================================================================
  static Map<String, dynamic> _isolatePipeline(Map<String, dynamic> args) {
    final Uint8List bytes = args['imageBytes'];
    final List<dynamic>? roi = args['roi'];

    // 1. Decode & Orientasi
    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) throw Exception('Gagal membaca format gambar.');
    decoded = img.bakeOrientation(decoded);

    final origW = decoded.width;
    final origH = decoded.height;

    // Terapkan ROI jika dipilih
    img.Image workImg = decoded;
    if (roi != null) {
      final rx = (roi[0] * origW).clamp(0, origW - 1).toInt();
      final ry = (roi[1] * origH).clamp(0, origH - 1).toInt();
      final rw = (roi[2] * origW).clamp(10, origW - rx).toInt();
      final rh = (roi[3] * origH).clamp(10, origH - ry).toInt();
      workImg = img.copyCrop(decoded, x: rx, y: ry, width: rw, height: rh);
    }

    // Perkecil agar proses cepat (sisi terpanjang maks 320 px)
    final int maxDim = 320;
    img.Image resized;
    if (workImg.width > maxDim || workImg.height > maxDim) {
      if (workImg.width >= workImg.height) {
        resized = img.copyResize(workImg, width: maxDim);
      } else {
        resized = img.copyResize(workImg, height: maxDim);
      }
    } else {
      resized = img.Image.from(workImg);
    }

    final int w = resized.width;
    final int h = resized.height;

    // Helper membuat thumbnail PNG kecil (maks 96 px)
    Map<String, dynamic> makeThumb(String label, img.Image im) {
      final t = img.copyResize(im, width: 96);
      return {'label': label, 'bytes': Uint8List.fromList(img.encodePng(t))};
    }

    // -------------------------------------------------------------------------
    // A. Image Processing Steps
    // -------------------------------------------------------------------------
    final List<Map<String, dynamic>> processingSteps = [];
    processingSteps.add(makeThumb('Resize', resized));

    // 1. Noise Reduction (Gaussian Blur ringan)
    final img.Image noiseReduced = img.gaussianBlur(img.Image.from(resized), radius: 1);
    processingSteps.add(makeThumb('Noise\nReduction', noiseReduced));

    // 2. Filtering (Median Filter 3x3)
    final img.Image filtered = _applyMedianFilter(noiseReduced);
    processingSteps.add(makeThumb('Filtering', filtered));

    // 3. Sharpening (Konvolusi kernel)
    final img.Image sharpened = _applySharpening(filtered);
    processingSteps.add(makeThumb('Sharpening', sharpened));

    // 4. CLAHE (Contrast Limited Adaptive Histogram Equalization pada kanal V/L)
    final img.Image claheImg = _applyClahe(sharpened);
    processingSteps.add(makeThumb('CLAHE', claheImg));

    // 5. Edge Detection (Sobel)
    final img.Image edgeImg = img.sobel(img.Image.from(sharpened));
    processingSteps.add(makeThumb('Edge\nDetection', edgeImg));

    // -------------------------------------------------------------------------
    // B. Image Segmentation Steps
    // -------------------------------------------------------------------------
    final List<Map<String, dynamic>> segmentationSteps = [];

    // 1. RGB to HSV Visualisasi
    final img.Image hsvVis = _visualizeHsv(noiseReduced);
    segmentationSteps.add(makeThumb('RGB to\nHSV', hsvVis));

    // 2. Color Segmentation & Masking (Estimasi latar belakang dari piksel tepi)
    final List<bool> fgMask = _segmentForeground(noiseReduced);

    final img.Image colorSegVis = _visualizeMaskOnImage(noiseReduced, fgMask, overlayColor: false);
    segmentationSteps.add(makeThumb('Color\nSegmentation', colorSegVis));

    // 3. K-Means Segmentation
    final img.Image kmeansVis = _visualizeKMeansColors(noiseReduced, fgMask);
    segmentationSteps.add(makeThumb('K-Means', kmeansVis));

    // 4. Masking (Hitam Putih)
    final img.Image maskImg = img.Image(width: w, height: h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final isFg = fgMask[y * w + x];
        maskImg.setPixelRgb(x, y, isFg ? 255 : 0, isFg ? 255 : 0, isFg ? 255 : 0);
      }
    }
    segmentationSteps.add(makeThumb('Masking', maskImg));

    // 5. Final Segmented (Pakaian dipertahankan, latar dibuat transparan / abu)
    final img.Image finalSeg = img.Image(width: w, height: h, numChannels: 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = noiseReduced.getPixel(x, y);
        if (fgMask[y * w + x]) {
          finalSeg.setPixelRgba(x, y, p.r.toInt(), p.g.toInt(), p.b.toInt(), 255);
        } else {
          finalSeg.setPixelRgba(x, y, 240, 240, 240, 60);
        }
      }
    }
    segmentationSteps.add(makeThumb('Final\nSegmented', finalSeg));

    // -------------------------------------------------------------------------
    // C. Color Extraction (K-Means pada piksel pakaian dari NOISE REDUCTION)
    // PENTING: Ambil dari noiseReduced agar warna asli tidak terdistorsi CLAHE
    // -------------------------------------------------------------------------
    final List<List<double>> fgLabPixels = [];
    final List<List<int>> fgRgbPixels = [];

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (fgMask[y * w + x]) {
          final p = noiseReduced.getPixel(x, y);
          final r = p.r.toInt();
          final g = p.g.toInt();
          final b = p.b.toInt();
          final lab = _rgbToCielab(r, g, b);
          fgLabPixels.add(lab);
          fgRgbPixels.add([r, g, b]);
        }
      }
    }

    // Jika fgPixels terlalu sedikit (<5%), fallback ke crop tengah
    if (fgLabPixels.isEmpty) {
      final cx = w ~/ 4;
      final cy = h ~/ 4;
      final cw = w ~/ 2;
      final ch = h ~/ 2;
      for (int y = cy; y < cy + ch; y++) {
        for (int x = cx; x < cx + cw; x++) {
          final p = noiseReduced.getPixel(x, y);
          final r = p.r.toInt();
          final g = p.g.toInt();
          final b = p.b.toInt();
          fgLabPixels.add(_rgbToCielab(r, g, b));
          fgRgbPixels.add([r, g, b]);
        }
      }
    }

    // Jalankan K-Means (k=3) di CIELAB
    final dominantLab = _kMeansDominantColor(fgLabPixels, k: 3);

    return {
      'lab': dominantLab,
      'processingSteps': processingSteps,
      'segmentationSteps': segmentationSteps,
      'origWidth': origW,
      'origHeight': origH,
    };
  }

  // ===========================================================================
  // COMPUTER VISION ALGORITHMS
  // ===========================================================================

  static img.Image _applyMedianFilter(img.Image src) {
    final w = src.width;
    final h = src.height;
    final dst = img.Image(width: w, height: h);

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (x == 0 || y == 0 || x == w - 1 || y == h - 1) {
          dst.setPixel(x, y, src.getPixel(x, y));
          continue;
        }
        final rVals = <int>[];
        final gVals = <int>[];
        final bVals = <int>[];

        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            final p = src.getPixel(x + dx, y + dy);
            rVals.add(p.r.toInt());
            gVals.add(p.g.toInt());
            bVals.add(p.b.toInt());
          }
        }
        rVals.sort();
        gVals.sort();
        bVals.sort();
        dst.setPixelRgb(x, y, rVals[4], gVals[4], bVals[4]);
      }
    }
    return dst;
  }

  static img.Image _applySharpening(img.Image src) {
    // Kernel Sharpening 3x3: [0, -1, 0; -1, 5, -1; 0, -1, 0]
    final w = src.width;
    final h = src.height;
    final dst = img.Image(width: w, height: h);

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (x == 0 || y == 0 || x == w - 1 || y == h - 1) {
          dst.setPixel(x, y, src.getPixel(x, y));
          continue;
        }
        final p = src.getPixel(x, y);
        final top = src.getPixel(x, y - 1);
        final bot = src.getPixel(x, y + 1);
        final l = src.getPixel(x - 1, y);
        final r = src.getPixel(x + 1, y);

        int rOut = (p.r * 5 - top.r - bot.r - l.r - r.r).toInt().clamp(0, 255);
        int gOut = (p.g * 5 - top.g - bot.g - l.g - r.g).toInt().clamp(0, 255);
        int bOut = (p.b * 5 - top.b - bot.b - l.b - r.b).toInt().clamp(0, 255);
        dst.setPixelRgb(x, y, rOut, gOut, bOut);
      }
    }
    return dst;
  }

  static img.Image _applyClahe(img.Image src) {
    // Implementasi CLAHE ringan pada kanal Y (kecerahan YCbCr) dengan grid 8x8 dan clipLimit 2.0
    final w = src.width;
    final h = src.height;
    final dst = img.Image(width: w, height: h);
    final numTilesX = 8;
    final numTilesY = 8;
    final tileW = (w / numTilesX).ceil();
    final tileH = (h / numTilesY).ceil();

    for (int ty = 0; ty < numTilesY; ty++) {
      for (int tx = 0; tx < numTilesX; tx++) {
        final x0 = tx * tileW;
        final y0 = ty * tileH;
        final x1 = min(x0 + tileW, w);
        final y1 = min(y0 + tileH, h);
        final count = (x1 - x0) * (y1 - y0);
        if (count == 0) continue;

        final hist = List<int>.filled(256, 0);
        for (int y = y0; y < y1; y++) {
          for (int x = x0; x < x1; x++) {
            final p = src.getPixel(x, y);
            final lum = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt().clamp(0, 255);
            hist[lum]++;
          }
        }

        // Clip limit
        final clip = (2.0 * count / 256).toInt();
        int excess = 0;
        for (int i = 0; i < 256; i++) {
          if (hist[i] > clip) {
            excess += hist[i] - clip;
            hist[i] = clip;
          }
        }
        final bonus = excess ~/ 256;
        for (int i = 0; i < 256; i++) {
          hist[i] += bonus;
        }

        // Cumulative distribution (CDF)
        final cdf = List<int>.filled(256, 0);
        int sum = 0;
        for (int i = 0; i < 256; i++) {
          sum += hist[i];
          cdf[i] = ((sum / count) * 255).round().clamp(0, 255);
        }

        // Terapkan ke piksel tile
        for (int y = y0; y < y1; y++) {
          for (int x = x0; x < x1; x++) {
            final p = src.getPixel(x, y);
            final lum = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).toInt().clamp(0, 255);
            final newLum = cdf[lum];
            final factor = lum > 0 ? newLum / lum : 1.0;

            final nr = (p.r * factor).round().clamp(0, 255);
            final ng = (p.g * factor).round().clamp(0, 255);
            final nb = (p.b * factor).round().clamp(0, 255);
            dst.setPixelRgb(x, y, nr, ng, nb);
          }
        }
      }
    }
    return dst;
  }

  static img.Image _visualizeHsv(img.Image src) {
    final dst = img.Image(width: src.width, height: src.height);
    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final p = src.getPixel(x, y);
        final hsv = _rgbToHsv(p.r.toInt(), p.g.toInt(), p.b.toInt());
        // Map Hue [0..360] -> [0..255], Sat [0..1] -> [0..255], Val [0..1] -> [0..255]
        final r = ((hsv[0] / 360.0) * 255).round().clamp(0, 255);
        final g = (hsv[1] * 255).round().clamp(0, 255);
        final b = (hsv[2] * 255).round().clamp(0, 255);
        dst.setPixelRgb(x, y, r, g, b);
      }
    }
    return dst;
  }

  static List<bool> _segmentForeground(img.Image src) {
    final w = src.width;
    final h = src.height;

    // 1. Ambil piksel tepi bingkai (border 5%) untuk mengestimasi warna latar belakang
    final bgLabSamples = <List<double>>[];
    final bw = max(2, (w * 0.05).round());
    final bh = max(2, (h * 0.05).round());

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (x < bw || x >= w - bw || y < bh || y >= h - bh) {
          final p = src.getPixel(x, y);
          bgLabSamples.add(_rgbToCielab(p.r.toInt(), p.g.toInt(), p.b.toInt()));
        }
      }
    }

    // Median L, a, b latar belakang
    bgLabSamples.sort((m1, m2) => m1[0].compareTo(m2[0]));
    final bgL = bgLabSamples[bgLabSamples.length ~/ 2][0];
    bgLabSamples.sort((m1, m2) => m1[1].compareTo(m2[1]));
    final bgA = bgLabSamples[bgLabSamples.length ~/ 2][1];
    bgLabSamples.sort((m1, m2) => m1[2].compareTo(m2[2]));
    final bgB = bgLabSamples[bgLabSamples.length ~/ 2][2];

    // 2. Tandai piksel foreground jika Delta E dari latar > ambang (misal 14.0)
    final fg = List<bool>.filled(w * h, false);
    final dEThreshold = 14.0;
    int fgCount = 0;

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = src.getPixel(x, y);
        final lab = _rgbToCielab(p.r.toInt(), p.g.toInt(), p.b.toInt());
        final dl = lab[0] - bgL;
        final da = lab[1] - bgA;
        final db = lab[2] - bgB;
        final dE = sqrt(dl * dl + da * da + db * db);

        if (dE > dEThreshold) {
          fg[y * w + x] = true;
          fgCount++;
        }
      }
    }

    // Bila area pakaian < 5% atau > 95%, fallback ke kotak tengah 50%
    final totalPx = w * h;
    final fgRatio = fgCount / totalPx;
    if (fgRatio < 0.05 || fgRatio > 0.95) {
      final cx = w ~/ 4;
      final cy = h ~/ 4;
      final cw = w ~/ 2;
      final ch = h ~/ 2;
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          fg[y * w + x] = (x >= cx && x < cx + cw && y >= cy && y < cy + ch);
        }
      }
    }

    return fg;
  }

  static img.Image _visualizeMaskOnImage(img.Image src, List<bool> mask, {bool overlayColor = true}) {
    final dst = img.Image(width: src.width, height: src.height);
    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final idx = y * src.width + x;
        final p = src.getPixel(x, y);
        if (mask[idx]) {
          dst.setPixel(x, y, p);
        } else {
          // Latar belakang digelapkan
          dst.setPixelRgb(x, y, (p.r * 0.2).toInt(), (p.g * 0.2).toInt(), (p.b * 0.2).toInt());
        }
      }
    }
    return dst;
  }

  static img.Image _visualizeKMeansColors(img.Image src, List<bool> mask) {
    // Tampilkan posterized color segmen
    final dst = img.Image(width: src.width, height: src.height);
    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final p = src.getPixel(x, y);
        // Kuadrisasi warna ke tingkat yang lebih bersih
        final r = (p.r ~/ 64) * 64 + 32;
        final g = (p.g ~/ 64) * 64 + 32;
        final b = (p.b ~/ 64) * 64 + 32;
        dst.setPixelRgb(x, y, r, g, b);
      }
    }
    return dst;
  }

  // ===========================================================================
  // K-MEANS COLOR EXTRACTION IN CIELAB
  // ===========================================================================
  static List<double> _kMeansDominantColor(List<List<double>> pixels, {int k = 3}) {
    if (pixels.isEmpty) return [50.0, 0.0, 0.0];
    if (pixels.length < k) return pixels.first;

    // Seed tetap untuk hasil deterministik
    final rand = Random(42);
    final centroids = <List<double>>[];
    for (int i = 0; i < k; i++) {
      final idx = ((i + 1) * pixels.length / (k + 1)).floor() % pixels.length;
      centroids.add(List<double>.from(pixels[idx]));
    }

    final assignments = List<int>.filled(pixels.length, 0);
    final maxIter = 10;

    for (int iter = 0; iter < maxIter; iter++) {
      bool changed = false;

      // 1. Assign pixel to nearest centroid
      for (int i = 0; i < pixels.length; i++) {
        final px = pixels[i];
        double bestDist = double.infinity;
        int bestC = 0;

        for (int c = 0; c < k; c++) {
          final cent = centroids[c];
          final dl = px[0] - cent[0];
          final da = px[1] - cent[1];
          final db = px[2] - cent[2];
          final dist = dl * dl + da * da + db * db;
          if (dist < bestDist) {
            bestDist = dist;
            bestC = c;
          }
        }

        if (assignments[i] != bestC) {
          assignments[i] = bestC;
          changed = true;
        }
      }

      if (!changed && iter > 0) break;

      // 2. Update centroids
      final sums = List.generate(k, (_) => [0.0, 0.0, 0.0]);
      final counts = List<int>.filled(k, 0);

      for (int i = 0; i < pixels.length; i++) {
        final c = assignments[i];
        sums[c][0] += pixels[i][0];
        sums[c][1] += pixels[i][1];
        sums[c][2] += pixels[i][2];
        counts[c]++;
      }

      for (int c = 0; c < k; c++) {
        if (counts[c] > 0) {
          centroids[c][0] = sums[c][0] / counts[c];
          centroids[c][1] = sums[c][1] / counts[c];
          centroids[c][2] = sums[c][2] / counts[c];
        }
      }
    }

    // Hitung klaster dengan anggota terbanyak
    final clusterSizes = List<int>.filled(k, 0);
    for (final a in assignments) {
      clusterSizes[a]++;
    }

    int largestCluster = 0;
    int maxCount = -1;
    for (int c = 0; c < k; c++) {
      if (clusterSizes[c] > maxCount) {
        maxCount = clusterSizes[c];
        largestCluster = c;
      }
    }

    return centroids[largestCluster];
  }

  // ===========================================================================
  // COLOR SPACE UTILITIES
  // ===========================================================================
  static List<double> _rgbToCielab(int r, int g, int b) {
    // 1. Linearize sRGB
    final rLin = r / 255.0;
    final gLin = g / 255.0;
    final bLin = b / 255.0;

    double pivot(double c) => (c > 0.04045) ? pow((c + 0.055) / 1.055, 2.4).toDouble() : c / 12.92;

    final R = pivot(rLin);
    final G = pivot(gLin);
    final B = pivot(bLin);

    // 2. XYZ (D65)
    final X = (R * 0.4124564 + G * 0.3575761 + B * 0.1804375) * 100.0;
    final Y = (R * 0.2126729 + G * 0.7151522 + B * 0.0721750) * 100.0;
    final Z = (R * 0.0193339 + G * 0.1191920 + B * 0.9503041) * 100.0;

    // D65 reference white
    const Xn = 95.047;
    const Yn = 100.000;
    const Zn = 108.883;

    double f(double t) {
      const delta = 6.0 / 29.0;
      return t > 0.008856 ? pow(t, 1.0 / 3.0).toDouble() : (7.787 * t) + (16.0 / 116.0);
    }

    final fx = f(X / Xn);
    final fy = f(Y / Yn);
    final fz = f(Z / Zn);

    final L = 116.0 * fy - 16.0;
    final aLab = 500.0 * (fx - fy);
    final bLab = 200.0 * (fy - fz);

    return [L, aLab, bLab];
  }

  static List<double> _rgbToHsv(int r, int g, int b) {
    final rf = r / 255.0;
    final gf = g / 255.0;
    final bf = b / 255.0;

    final mx = max(rf, max(gf, bf));
    final mn = min(rf, min(gf, bf));
    final df = mx - mn;

    double h = 0.0;
    if (df > 0) {
      if (mx == rf) {
        h = 60.0 * (((gf - bf) / df) % 6);
      } else if (mx == gf) {
        h = 60.0 * (((bf - rf) / df) + 2);
      } else {
        h = 60.0 * (((rf - gf) / df) + 4);
      }
    }
    if (h < 0) h += 360.0;

    final s = mx == 0 ? 0.0 : (df / mx);
    final v = mx;

    return [h, s, v];
  }
}
