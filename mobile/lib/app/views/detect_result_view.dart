import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/detect_result_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/vision_service.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

/// Halaman Hasil Deteksi Warna ("AI Color Detection Studio") persis Mockup:
/// - Kartu Info File (thumbnail foto, nama file, ukuran, resolusi, sumber)
/// - Bagian "Tahapan Image Processing" (scroll horizontal, expandable)
/// - Bagian "Tahapan Image Segmentation" (scroll horizontal, expandable)
/// - Kartu "Hasil Ekstraksi Warna" (swatch, nama, HEX, RGB, HSV, Delta E)
/// - Tombol "Lihat Rekomendasi AI ->"
class DetectResultView extends GetView<DetectResultController> {
  const DetectResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final result = controller.detectionResult;
    final color = AppUtils.hexToColor(result.hex);
    final isDeltaEOk = result.deltaE <= kMaxDeltaE;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Color Detection Studio'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textNavy, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Kartu File Pakaian
                _buildFileHeaderCard(result),
                const SizedBox(height: 16),

                // 2. Tahapan Image Processing
                _buildStepsSection(
                  title: 'Tahapan Image Processing',
                  icon: Icons.settings_suggest_outlined,
                  isExpanded: controller.isProcessingStepsExpanded,
                  onToggle: controller.toggleProcessingSteps,
                  steps: result.processingSteps,
                ),
                const SizedBox(height: 16),

                // 3. Tahapan Image Segmentation
                _buildStepsSection(
                  title: 'Tahapan Image Segmentation',
                  icon: Icons.layers_outlined,
                  isExpanded: controller.isSegmentationStepsExpanded,
                  onToggle: controller.toggleSegmentationSteps,
                  steps: result.segmentationSteps,
                ),
                const SizedBox(height: 16),

                // 4. Kartu Hasil Ekstraksi Warna
                _buildExtractionResultCard(result, color, isDeltaEOk),
                const SizedBox(height: 24),

                // 5. Tombol Lihat Rekomendasi AI
                PrimaryButton(
                  text: 'Lihat Rekomendasi AI',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: controller.proceedToAiRecommendation,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileHeaderCard(DetectionResult result) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              result.originalBytes,
              width: 76,
              height: 76,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.fileName,
                  style: const TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.image_outlined, size: 14, color: AppTheme.textLight),
                    const SizedBox(width: 6),
                    Text(
                      '${result.formattedFileSize} (${result.width} × ${result.height} px)',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.folder_outlined, size: 14, color: AppTheme.textLight),
                    const SizedBox(width: 6),
                    Text(
                      'Sumber: ${result.source}',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsSection({
    required String title,
    required IconData icon,
    required RxBool isExpanded,
    required VoidCallback onToggle,
    required List<StepThumbnail> steps,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Row(
              children: [
                Icon(icon, color: AppTheme.primaryGradientStart, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Obx(() => Icon(
                      isExpanded.value ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: AppTheme.textLight,
                    )),
              ],
            ),
          ),
          Obx(() {
            if (!isExpanded.value) return const SizedBox.shrink();
            return Column(
              children: [
                const SizedBox(height: 12),
                SizedBox(
                  height: 108,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: steps.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final s = steps[index];
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.cardBorder, width: 1.2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.memory(s.pngBytes, fit: BoxFit.cover),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildExtractionResultCard(DetectionResult result, Color color, bool isDeltaEOk) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.colorize_rounded, color: AppTheme.primaryGradientStart, size: 18),
              SizedBox(width: 8),
              Text(
                'Hasil Ekstraksi Warna',
                style: TextStyle(
                  color: AppTheme.textNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Swatch Besar dan Label Nama Warna
              Column(
                children: [
                  Container(
                    width: 76,
                    height: 54,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBorder.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      result.name,
                      style: const TextStyle(
                        color: AppTheme.textNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              // Nilai Parameter Warna
              Expanded(
                child: Column(
                  children: [
                    _colorParamRow('HEX', result.hex),
                    const SizedBox(height: 4),
                    _colorParamRow('RGB', '(${result.rgb[0]}, ${result.rgb[1]}, ${result.rgb[2]})'),
                    const SizedBox(height: 4),
                    _colorParamRow('HSV', '(${result.hsv[0].toStringAsFixed(0)}°, ${(result.hsv[1]).toStringAsFixed(0)}%, ${(result.hsv[2]).toStringAsFixed(0)}%)'),
                    const SizedBox(height: 4),
                    _colorParamRow('ΔE (Delta E)', '${result.deltaE.toStringAsFixed(2)} ${isDeltaEOk ? '✓' : '(Tinggi)'}'),
                  ],
                ),
              ),
            ],
          ),
          if (!isDeltaEOk) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Catatan: Nilai Delta E cukup tinggi dari referensi terdekat. Anda dapat tetap melanjutkan atau mengambil ulang foto.',
                style: TextStyle(color: Colors.orange, fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _colorParamRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textLight, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        const Text(': ', style: TextStyle(color: AppTheme.textLight, fontSize: 11)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 11,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
