import 'dart:typed_data';

/// Model hasil pemrosesan Computer Vision on-device (ColorFit V15.4)
class DetectionResult {
  // Informasi utama (representasi dominan / item utama untuk kompatibilitas ke AI recommendation)
  final String name;
  final String hex;
  final List<int> rgb;
  final List<double> hsv;
  final List<double> lab;
  final double deltaE;

  // Visualisasi pipeline (sesuai Colab V15.4)
  final List<StepThumbnail> processingSteps; // 1. Asli, 2. Resize, 3. Noise Reduction, 4. Filtering, 5. Sharpening
  final List<OutfitSegmentMask> segmentationMasks; // Mask tiap item outfit
  final List<OutfitItemDetection> detectedItems; // Deteksi item pakaian (Topi/Kerudung, Outer, Baju, Celana, Sepatu)

  // Estimasi Tinggi Badan & Pose Keypoints (YOLO Pose + Height V2)
  final double estimatedHeightCm;
  final PoseDetectionResult poseResult;

  // Anotasi utuh (Foto dengan bounding box per item + pose skeleton)
  final Uint8List annotatedImageBytes;

  // Metadata file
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
    required this.segmentationMasks,
    required this.detectedItems,
    required this.estimatedHeightCm,
    required this.poseResult,
    required this.annotatedImageBytes,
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

/// Item deteksi pakaian (Topi, Kerudung, Outer, Baju, Celana, Rok, Sepatu)
class OutfitItemDetection {
  final String item; // 'Topi', 'Outer', 'Baju', 'Celana', 'Sepatu', 'Kerudung'
  final String colorName; // misal 'Hitam', 'Biru', 'Tosca'
  final String hex;
  final List<int> rgb;
  final List<double> hsv;
  final double confidence; // 0.0 - 1.0
  final int pixelCount; // Jumlah piksel terpilih
  final Uint8List cropImageBytes; // Foto Asli area item
  final Uint8List maskObjectBytes; // Mask Objek (tint kuning)
  final Uint8List selectedPixelsBytes; // Piksel Warna Terpilih (titik hijau sampling)
  final Uint8List binaryMaskBytes; // Mask Piksel Warna (biner hitam-putih)

  OutfitItemDetection({
    required this.item,
    required this.colorName,
    required this.hex,
    required this.rgb,
    required this.hsv,
    required this.confidence,
    required this.pixelCount,
    required this.cropImageBytes,
    required this.maskObjectBytes,
    required this.selectedPixelsBytes,
    required this.binaryMaskBytes,
  });
}

/// Mask biner per item pada tahapan image segmentation
class OutfitSegmentMask {
  final String label; // misal 'Topi', 'Outer', 'Baju', 'Celana', 'Sepatu'
  final Uint8List maskBytes; // gambar biner hitam-putih

  OutfitSegmentMask({required this.label, required this.maskBytes});
}

/// Hasil deteksi 17 Keypoints YOLO Pose
class PoseDetectionResult {
  final int visibleCount; // e.g. 17
  final int totalCount; // 17
  final bool isQualityOk; // true jika kepala & kaki terlihat
  final List<KeypointItem> keypoints;
  final Uint8List skeletonVisualBytes; // Gambar visualisasi stickman / pose

  PoseDetectionResult({
    required this.visibleCount,
    this.totalCount = 17,
    required this.isQualityOk,
    required this.keypoints,
    required this.skeletonVisualBytes,
  });
}

/// Status per titik keypoint
class KeypointItem {
  final String name; // e.g. 'Hidung', 'Bahu Kiri', etc.
  final double x;
  final double y;
  final double confidence;
  final bool isVisible;

  KeypointItem({
    required this.name,
    required this.x,
    required this.y,
    required this.confidence,
    required this.isVisible,
  });
}

/// Thumbnail per tahapan image processing
class StepThumbnail {
  final String label;
  final String subtitle;
  final Uint8List pngBytes;

  StepThumbnail({
    required this.label,
    this.subtitle = '',
    required this.pngBytes,
  });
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
