import 'dart:math';

/// Implementasi Ekstraksi Warna dan Klasifikasi Keluarga Warna
/// Persis Mengikuti Logika Cell 15 Google Colab V15.4 (ColorFit V8 - Ekstraksi Warna Foto Asli).
class ColabColorExtractor {
  /// Klasifikasi keluarga warna dari median HSV dan RGB
  /// Mengikuti Cell 15 fungsi classify_color_family_hsv
  static String classifyColorFamilyHsv({
    required double h, // 0 - 180 (OpenCV scale: 0-179)
    required double s, // 0 - 255 (OpenCV scale)
    required double v, // 0 - 255 (OpenCV scale)
    double? r,
    double? g,
    double? b,
  }) {
    // 1) Cokelat gelap diperiksa SEBELUM hitam.
    // Ciri: hue merah-oranye/cokelat, saturasi nyata, kanal R > G > B.
    // Ini mencegah dark brown/saddle brown masuk keluarga hitam hanya karena V rendah.
    final bool brownHue = (h >= 3 && h <= 28);
    final bool brownChroma = (s >= 38);
    final bool brownRgbOrder = (r != null && g != null && b != null) &&
        (r >= g * 1.10) &&
        (g >= b * 1.04);

    if (brownHue && brownChroma && (brownRgbOrder || s >= 75)) {
      return 'cokelat';
    }

    // 2) Olive/army harus masuk hijau, bukan kuning/cokelat.
    if (r != null && g != null && b != null) {
      final bool greenOverRed = g >= (r * 0.90);
      final bool blueBelowGreen = b <= (g * 0.94);
      final bool oliveHueBand = (h >= 18 && h <= 48);
      final bool mutedOrDark = (s >= 28 && v <= 220);
      if (oliveHueBand && greenOverRed && blueBelowGreen && mutedOrDark) {
        return 'hijau';
      }
    }

    // 3) Hitam hanya jika sangat gelap dan hampir tidak memiliki chroma.
    if (v <= 42 && s <= 95) return 'hitam';
    if (v <= 62 && s <= 48) return 'hitam';

    // Netral
    if (s <= 25) {
      if (v >= 205) return 'putih';
      if (v <= 105) return 'hitam';
      return 'abu-abu';
    }

    // Cream / beige: terang, saturasi rendah sampai sedang.
    if (h >= 8 && h <= 34 && s <= 105 && v >= 145) {
      return 'cream';
    }

    // Cokelat sedang / terang
    if (h >= 3 && h <= 28 && s >= 32 && v < 205) {
      if (r == null || g == null || b == null || (r >= g * 1.06 && g >= b * 1.02)) {
        return 'cokelat';
      }
    }

    if (h < 4 || h >= 171) {
      return (v >= 150 && s <= 150) ? 'pink' : 'merah';
    }
    if (h >= 4 && h < 11) {
      return (v >= 170 && s >= 140) ? 'merah' : 'cokelat';
    }
    if (h >= 11 && h < 20) return 'oranye';
    if (h >= 20 && h < 34) return 'kuning';
    if (h >= 34 && h < 86) return 'hijau';
    if (h >= 86 && h < 132) return 'biru';
    if (h >= 132 && h < 160) return 'ungu';
    if (h >= 160 && h <= 179) return 'pink';

    return 'tidak diketahui';
  }

  /// Deskripsi varian nama warna spesifik
  /// Mengikuti Cell 15 fungsi describe_color_variant
  static String describeColorVariant({
    required String family,
    required String cssName,
    required double hDeg,
    required double sPct,
    required double vPct,
  }) {
    final css = cssName.toLowerCase();

    if (family == 'hijau') {
      if ({'olive', 'olivedrab', 'darkolivegreen', 'darkkhaki', 'yellowgreen'}.contains(css)) {
        return 'hijau army';
      }
      if (vPct >= 72 && sPct <= 55) return 'hijau muda';
      if (vPct <= 42) return 'hijau tua';
      return 'hijau';
    }

    if (family == 'biru') {
      if ({'navy', 'midnightblue', 'darkblue'}.contains(css)) {
        return 'biru navy';
      }
      if (vPct >= 72) return 'biru muda';
      if (vPct <= 42) return 'biru tua';
      return 'biru';
    }

    if (family == 'ungu') {
      if (vPct >= 72) return 'ungu muda';
      if (vPct <= 42) return 'ungu tua';
      return 'ungu';
    }

    if (family == 'pink') {
      if (vPct >= 78) return 'pink muda';
      if (vPct <= 48) return 'pink tua';
      return 'pink';
    }

    if (family == 'merah') {
      if ({'maroon', 'darkred', 'firebrick'}.contains(css) || vPct <= 45) {
        return 'merah tua';
      }
      if (vPct >= 72) return 'merah muda';
      return 'merah';
    }

    if (family == 'oranye') {
      if (vPct >= 72) return 'oranye muda';
      if (vPct <= 45) return 'oranye tua';
      return 'oranye';
    }

    if (family == 'kuning') {
      if (vPct >= 78 && sPct <= 60) return 'kuning muda';
      if (vPct <= 52) return 'kuning tua';
      return 'kuning';
    }

    if (family == 'cokelat') {
      if ({'sandybrown', 'burlywood', 'tan', 'peru'}.contains(css) || vPct >= 62) {
        return 'cokelat muda';
      }
      if ({'saddlebrown', 'sienna', 'chocolate', 'brown'}.contains(css) || vPct <= 48) {
        return 'cokelat tua';
      }
      return 'cokelat';
    }

    if (family == 'cream') {
      if ({'beige', 'linen', 'oldlace', 'antiquewhite', 'wheat'}.contains(css)) {
        return 'cream beige';
      }
      return 'cream';
    }

    if (family == 'abu-abu') {
      if (vPct >= 72) return 'abu-abu muda';
      if (vPct <= 42) return 'abu-abu tua';
      return 'abu-abu';
    }

    if (family == 'putih') return 'putih';
    if (family == 'hitam') return 'hitam';
    return family;
  }

  /// Konversi RGB ke CIELAB D65 persis OpenCV/Colab
  static List<double> rgbToLab(int r, int g, int b) {
    double rf = r / 255.0;
    double gf = g / 255.0;
    double bf = b / 255.0;

    rf = (rf > 0.04045) ? pow((rf + 0.055) / 1.055, 2.4).toDouble() : (rf / 12.92);
    gf = (gf > 0.04045) ? pow((gf + 0.055) / 1.055, 2.4).toDouble() : (gf / 12.92);
    bf = (bf > 0.04045) ? pow((bf + 0.055) / 1.055, 2.4).toDouble() : (bf / 12.92);

    final x = (rf * 0.4124564 + gf * 0.3575761 + bf * 0.1804375) / 0.95047;
    final y = (rf * 0.2126729 + gf * 0.7151522 + bf * 0.0721750) / 1.00000;
    final z = (rf * 0.0193339 + gf * 0.1191920 + bf * 0.9503041) / 1.08883;

    double f(double t) => (t > 0.008856) ? pow(t, 1.0 / 3.0).toDouble() : (7.787 * t + 16.0 / 116.0);

    final fx = f(x);
    final fy = f(y);
    final fz = f(z);

    final l = 116.0 * fy - 16.0;
    final a = 500.0 * (fx - fy);
    final bLab = 200.0 * (fy - fz);

    return [l, a, bLab];
  }

  /// Delta E CIE76 (Euclidean distance di ruang Lab)
  static double deltaE(List<double> lab1, List<double> lab2) {
    final dl = lab1[0] - lab2[0];
    final da = lab1[1] - lab2[1];
    final db = lab1[2] - lab2[2];
    return sqrt(dl * dl + da * da + db * db);
  }
}
