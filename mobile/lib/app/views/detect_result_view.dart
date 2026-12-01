import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/detect_result_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Hasil Analisis Outfit ("ColorFit AI — Hasil Analisis Outfit")
/// Sesuai Mockup Baru dan Pipeline Google Colab V15.4:
/// 1. Header: Foto Anotasi Utuh + Ringkasan Deteksi (4-5 item) + Estimasi Tinggi Badan + Kualitas Pose (17/17 Keypoints).
/// 2. Warna Setiap Item (Hasil Ekstraksi Warna): Swatch & Nilai HEX tiap item.
/// 3. Detail Proses Analisis Computer Vision:
///    - Tahap 1: Tahapan Image Processing (5 langkah horizontal bertahap)
///    - Tahap 2: Tahapan Image Segmentation (Masking per item outfit)
///    - Tahap 3: Diagnostik Mask & Pixel (4 panel: Foto Asli, Mask Objek, Piksel Terpilih, Mask Biner)
///    - Tahap 4: YOLO Pose (Keypoints Tubuh 17 Titik + Checklist)
/// 4. Tombol: "Lihat Rekomendasi Warna Outfit ->"
class DetectResultView extends GetView<DetectResultController> {
  const DetectResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final result = controller.detectionResult;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: const [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.primaryGradientStart),
                SizedBox(width: 4),
                Text('ColorFit AI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryGradientStart)),
              ],
            ),
            Text('Hasil Analisis Outfit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textNavy)),
          ],
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textNavy, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. KARTU UTAMA: Foto Anotasi + Ringkasan + Estimasi Tinggi + Pose
                _buildTopAnalysisSummary(result),
                const SizedBox(height: 16),

                // 2. WARNA SETIAP ITEM (HASIL EKSTRAKSI WARNA)
                _buildColorExtractionSummary(result),
                const SizedBox(height: 16),

                // 3. HEADER DETAIL PROSES ANALISIS COMPUTER VISION
                _buildSectionHeaderCard('Detail Proses Analisis Computer Vision', Icons.auto_awesome_motion_rounded),
                const SizedBox(height: 12),

                // 4. TAHAP 1: TAHAPAN IMAGE PROCESSING
                _buildImageProcessingSection(result),
                const SizedBox(height: 14),

                // 5. TAHAP 2: TAHAPAN IMAGE SEGMENTATION
                _buildImageSegmentationSection(result),
                const SizedBox(height: 14),

                // 6. TAHAP 3: DIAGNOSTIK MASK & PIXEL (INTERAKTIF TAB PER ITEM)
                _buildMaskPixelDiagnosticSection(result),
                const SizedBox(height: 14),

                // 7. TAHAP 4: YOLO POSE — KEYPOINTS TUBUH
                _buildYoloPoseSection(result),
                const SizedBox(height: 24),

                // 8. TOMBOL KE REKOMENDASI AI
                PrimaryButton(
                  text: 'Lihat Rekomendasi Warna Outfit',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: controller.proceedToAiRecommendation,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. KARTU ATAS: Foto Anotasi, Ringkasan, Tinggi Badan, Kualitas Pose
  // ===========================================================================
  Widget _buildTopAnalysisSummary(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto Anotasi Full Body
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              result.annotatedImageBytes,
              width: 120,
              height: 240,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),

          // Kolom Kanan: Ringkasan Deteksi + Estimasi Tinggi + Kualitas Pose
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ringkasan Deteksi Item
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 16),
                    const SizedBox(width: 4),
                    const Text('Ringkasan Deteksi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 20, top: 2),
                  child: Text(
                    '${result.detectedItems.length} item terdeteksi',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),

                // List Icon Item
                ...result.detectedItems.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        _getItemIcon(item.item),
                        const SizedBox(width: 6),
                        Text(item.item, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textNavy)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),

                // Card Estimasi Tinggi Badan
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGradientStart.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.primaryGradientStart.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.accessibility_new_rounded, color: AppTheme.primaryGradientStart, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Estimasi Tinggi Badan', style: TextStyle(fontSize: 10, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
                            Text(
                              '${result.estimatedHeightCm.toStringAsFixed(1)} cm',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textNavy),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Card Kualitas Pose (YOLO Pose)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Kualitas Pose (YOLO Pose)', style: TextStyle(fontSize: 9.5, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              '${result.poseResult.visibleCount} / 17',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blue),
                            ),
                            const Text('Keypoints Terdeteksi', style: TextStyle(fontSize: 9, color: AppTheme.textLight)),
                          ],
                        ),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          result.poseResult.skeletonVisualBytes,
                          width: 32,
                          height: 52,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. WARNA SETIAP ITEM (HASIL EKSTRAKSI WARNA)
  // ===========================================================================
  Widget _buildColorExtractionSummary(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.palette_outlined, size: 16, color: AppTheme.primaryGradientStart),
              SizedBox(width: 6),
              Text(
                'Warna Setiap Item (Hasil Ekstraksi Warna)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: result.detectedItems.map((item) {
                final col = AppUtils.hexToColor(item.hex);
                return Container(
                  width: 78,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.bgGradientTop,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    children: [
                      // Thumbnail Crop
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          item.cropImageBytes,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(item.item, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppTheme.textNavy)),
                      Text(item.colorName, style: const TextStyle(fontSize: 9.5, color: AppTheme.textLight)),
                      Text('Conf: ${item.confidence.toStringAsFixed(2)}', style: const TextStyle(fontSize: 8, color: AppTheme.textLight)),
                      const SizedBox(height: 4),
                      // Swatch Kotak
                      Container(
                        width: double.infinity,
                        height: 18,
                        decoration: BoxDecoration(
                          color: col,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(item.hex, style: const TextStyle(fontSize: 8.5, fontFamily: 'monospace', fontWeight: FontWeight.w600, color: AppTheme.textNavy)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. TAHAP 1: TAHAPAN IMAGE PROCESSING (5 LANGKAH COLAB)
  // ===========================================================================
  Widget _buildImageProcessingSection(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppTheme.primaryGradientStart, shape: BoxShape.circle),
                child: const Text('1', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tahapan Image Processing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy)),
                    Text('Praproses gambar untuk meningkatkan kualitas deteksi', style: TextStyle(fontSize: 10, color: AppTheme.textLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: result.processingSteps.asMap().entries.map((entry) {
                final idx = entry.key;
                final step = entry.value;
                final isLast = idx == result.processingSteps.length - 1;

                return Row(
                  children: [
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            step.pngBytes,
                            width: 60,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(step.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppTheme.textNavy)),
                        if (step.subtitle.isNotEmpty)
                          Text(step.subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 8, color: AppTheme.textLight)),
                      ],
                    ),
                    if (!isLast)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.textLight),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. TAHAP 2: TAHAPAN IMAGE SEGMENTATION
  // ===========================================================================
  Widget _buildImageSegmentationSection(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppTheme.primaryGradientStart, shape: BoxShape.circle),
                child: const Text('2', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tahapan Image Segmentation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy)),
                    Text('Memisahkan area setiap item outfit menggunakan segmentasi (masking)', style: TextStyle(fontSize: 10, color: AppTheme.textLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: result.segmentationMasks.asMap().entries.map((entry) {
                final idx = entry.key;
                final mask = entry.value;
                final isLast = idx == result.segmentationMasks.length - 1;

                return Row(
                  children: [
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            color: Colors.black,
                            child: Image.memory(
                              mask.maskBytes,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(mask.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textNavy)),
                      ],
                    ),
                    if (!isLast)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.textLight),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. TAHAP 3: DIAGNOSTIK MASK & PIXEL (INTERAKTIF TAB PER ITEM)
  // ===========================================================================
  Widget _buildMaskPixelDiagnosticSection(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppTheme.primaryGradientStart, shape: BoxShape.circle),
                child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Diagnostik Mask & Pixel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy)),
                    Text('Analisis detail area warna pada setiap item (mask, piksel, dan nilai warna)', style: TextStyle(fontSize: 10, color: AppTheme.textLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tab Pilihan Item (Topi, Outer, Baju, Celana, Sepatu)
          Obx(() {
            final active = controller.selectedDiagnosticItem.value;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: result.detectedItems.map((item) {
                  final isSelected = item.item.toLowerCase() == active.toLowerCase();
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(item.item),
                      selected: isSelected,
                      onSelected: (_) => controller.selectDiagnosticItem(item.item),
                      selectedColor: AppTheme.primaryGradientStart,
                      backgroundColor: AppTheme.bgGradientTop,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : AppTheme.textNavy,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: isSelected ? AppTheme.primaryGradientStart : AppTheme.cardBorder),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          }),
          const SizedBox(height: 12),

          // 4 Panel Diagnostik untuk Item yang Aktif
          Obx(() {
            final activeName = controller.selectedDiagnosticItem.value;
            final activeItem = result.detectedItems.firstWhere(
              (it) => it.item.toLowerCase() == activeName.toLowerCase(),
              orElse: () => result.detectedItems.first,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _diagnosticPanel('1. Foto Asli\n(Area ${activeItem.item})', activeItem.cropImageBytes),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.textLight),
                      const SizedBox(width: 6),
                      _diagnosticPanel('2. Mask Objek\n(Area Terpilih)', activeItem.maskObjectBytes),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.textLight),
                      const SizedBox(width: 6),
                      _diagnosticPanel('3. Piksel Terpilih\n(Titik Sampling)', activeItem.selectedPixelsBytes),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.textLight),
                      const SizedBox(width: 6),
                      _diagnosticPanel('4. Mask Piksel\n(Hasil Biner)', activeItem.binaryMaskBytes),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Kotak Parameter Warna Terpilih
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.bgGradientTop,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppUtils.hexToColor(activeItem.hex),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            _paramText('Warna', activeItem.colorName),
                            _paramText('HEX', activeItem.hex),
                            _paramText('RGB', '(${activeItem.rgb[0]}, ${activeItem.rgb[1]}, ${activeItem.rgb[2]})'),
                            _paramText('HSV', '(${activeItem.hsv[0].toStringAsFixed(0)}°, ${activeItem.hsv[1].toStringAsFixed(0)}%, ${activeItem.hsv[2].toStringAsFixed(0)}%)'),
                            _paramText('Jumlah Piksel', '${activeItem.pixelCount} px'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _diagnosticPanel(String title, Uint8List imgBytes) {
    return Column(
      children: [
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 8.5, color: AppTheme.textLight, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            imgBytes,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        ),
      ],
    );
  }

  Widget _paramText(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontSize: 10, color: AppTheme.textLight, fontWeight: FontWeight.w600)),
        Text(value, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textNavy)),
      ],
    );
  }

  // ===========================================================================
  // 6. TAHAP 4: YOLO POSE — KEYPOINTS TUBUH
  // ===========================================================================
  Widget _buildYoloPoseSection(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppTheme.primaryGradientStart, shape: BoxShape.circle),
                child: const Text('4', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOLO Pose — (Keypoints Tubuh)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textNavy)),
                    Text('Deteksi 17 titik anggota tubuh untuk analisis postur dan estimasi tinggi badan', style: TextStyle(fontSize: 10, color: AppTheme.textLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Visual Stickman
              Container(
                width: 90,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        result.poseResult.skeletonVisualBytes,
                        width: 70,
                        height: 110,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${result.poseResult.visibleCount} / 17',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Checklist 17 Keypoints
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Detail Keypoints (17 Titik)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textNavy)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: result.poseResult.keypoints.map((kp) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 12, color: AppTheme.primaryGradientStart),
                            const SizedBox(width: 3),
                            Text(kp.name, style: const TextStyle(fontSize: 9.5, color: AppTheme.textNavy)),
                          ],
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeaderCard(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryGradientStart),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textNavy)),
      ],
    );
  }

  Widget _getItemIcon(String item) {
    final lower = item.toLowerCase();
    IconData icon = Icons.checkroom_rounded;
    if (lower.contains('topi') || lower.contains('kerudung') || lower.contains('hijab')) {
      icon = Icons.face_rounded;
    } else if (lower.contains('celana') || lower.contains('rok')) {
      icon = Icons.airline_seat_legroom_extra_rounded;
    } else if (lower.contains('sepatu')) {
      icon = Icons.skateboarding_rounded;
    }
    return Icon(icon, size: 15, color: AppTheme.primaryGradientStart);
  }
}
