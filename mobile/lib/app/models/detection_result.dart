import 'dart:typed_data';

/// Model hasil pemrosesan Computer Vision on-device
class DetectionResult {
  final String name;
  final String hex;
  final List<int> rgb;
  final List<double> hsv;
  final List<double> lab;
  final double deltaE;
  final List<StepThumbnail> processingSteps;
  final List<StepThumbnail> segmentationSteps;
  final String fileName;
  final int fileSizeBytes;
  final int width;
  final int height;
  final String source; // 'Kamera' atau 'Galeri Perangkat'
  final Uint8List originalBytes;

  DetectionResult({
    required this.name,
    required this.hex,
    required this.rgb,
    required this.hsv,
    required this.lab,
    required this.deltaE,
    required this.processingSteps,
    required this.segmentationSteps,
    required this.fileName,
    required this.fileSizeBytes,
    required this.width,
    required this.height,
    required this.source,
    required this.originalBytes,
  });

  String get formattedFileSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Thumbnail per tahapan image processing / segmentation
class StepThumbnail {
  final String label;
  final Uint8List pngBytes;

  StepThumbnail({required this.label, required this.pngBytes});
}

/// Referensi warna terdaftar dari color_reference.csv
class ColorReference {
  final String name;
  final String hex;
  final int red;
  final int green;
  final int blue;
  final double hue;
  final double saturation;
  final double value;
  final double l;
  final double a;
  final double b;

  ColorReference({
    required this.name,
    required this.hex,
    required this.red,
    required this.green,
    required this.blue,
    required this.hue,
    required this.saturation,
    required this.value,
    required this.l,
    required this.a,
    required this.b,
  });

  factory ColorReference.fromCsvLine(String line) {
    final parts = line.split(',');
    return ColorReference(
      name: parts[0].trim(),
      hex: parts[1].trim(),
      red: int.parse(parts[2].trim()),
      green: int.parse(parts[3].trim()),
      blue: int.parse(parts[4].trim()),
      hue: double.parse(parts[5].trim()),
      saturation: double.parse(parts[6].trim()),
      value: double.parse(parts[7].trim()),
      l: double.parse(parts[8].trim()),
      a: double.parse(parts[9].trim()),
      b: double.parse(parts[10].trim()),
    );
  }
}
