import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/ai_recommendation_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/primary_button.dart';

class AiRecommendationView extends GetView<AiRecommendationController> {
  const AiRecommendationView({super.key});

  static const Color _deepPurple = Color(0xFF6A3FA8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 72,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.textNavy,
            size: 24,
          ),
          onPressed: () => Get.back(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.spa_rounded,
                  color: AppTheme.primaryGradientStart,
                  size: 20,
                ),
                SizedBox(width: 4),
                Text(
                  'ColorFit',
                  style: TextStyle(
                    color: AppTheme.primaryGradientStart,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            SizedBox(height: 2),
            Text(
              'AI Fashion Intelligence Dashboard',
              style: TextStyle(
                color: AppTheme.textNavy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() {
                  final msg = controller.saveErrorMessage.value;
                  if (msg.isEmpty) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.orange.withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            msg,
                            style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: controller.retrySave,
                          child: const Text(
                            'Coba Lagi',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                Obx(
                  () => controller.isLoading.value
                      ? const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: LinearProgressIndicator(minHeight: 3),
                        )
                      : const SizedBox.shrink(),
                ),
                Obx(() => _buildDetectionSummaryCard()),
                const SizedBox(height: 12),
                _buildDetectedItemColorsSection(),
                const SizedBox(height: 12),
                Obx(() => _buildDecisionTreeSection()),
                const SizedBox(height: 12),
                Obx(() => _buildKnnSection()),
                const SizedBox(height: 12),
                Obx(() => _buildModelComparisonSection()),
                const SizedBox(height: 12),
                Obx(() => _buildBestModelSection()),
                const SizedBox(height: 12),
                Obx(() => _buildFinalRecommendationSection()),
                const SizedBox(height: 12),
                Obx(() => _buildOutfitRecommendationSection()),
                const SizedBox(height: 20),
                PrimaryButton(
                  text: 'Kembali ke Beranda',
                  icon: Icons.home_rounded,
                  onPressed: () => Get.offAllNamed(Routes.MAIN),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Ringkasan hasil Computer Vision dari halaman VisiKom
  // ---------------------------------------------------------------------------
  Widget _buildDetectionSummaryCard() {
    final result = controller.detectionResult;
    final items = result?.detectedItems ?? const [];
    final imageBytes =
        result?.annotatedImageBytes ?? controller.originalImageBytes;
    final localPath = controller.localImagePath.value;

    Widget image;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      image = Image.memory(imageBytes, fit: BoxFit.cover);
    } else if (localPath.isNotEmpty && File(localPath).existsSync()) {
      image = Image.file(File(localPath), fit: BoxFit.cover);
    } else {
      image = const Center(
        child: Icon(
          Icons.checkroom_rounded,
          color: AppTheme.primaryGradientStart,
          size: 38,
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.success,
                size: 21,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ringkasan Deteksi',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'TERANALISIS',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 112, height: 174, child: image),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${items.length} item terdeteksi',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 9),
                    if (items.isEmpty)
                      const Text(
                        'Detail item VisiKom tidak tersedia pada data ini.',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      )
                    else
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.checkroom_rounded,
                                color: _deepPurple,
                                size: 16,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  item.item,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textNavy,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (result != null) ...[
                      const SizedBox(height: 5),
                      _infoMetric(
                        Icons.height_rounded,
                        'Estimasi tinggi badan',
                        '${result.estimatedHeightCm.toStringAsFixed(1)} cm',
                      ),
                      const SizedBox(height: 7),
                      _infoMetric(
                        Icons.accessibility_new_rounded,
                        'Kualitas pose',
                        '${result.poseResult.visibleCount}/${result.poseResult.totalCount} keypoints',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoMetric(IconData icon, String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F1FB),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: _deepPurple, size: 17),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 9,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Warna hasil ekstraksi per item dari VisiKom
  // ---------------------------------------------------------------------------
  Widget _buildDetectedItemColorsSection() {
    final items = controller.detectionResult?.detectedItems ?? const [];

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.palette_outlined, color: _deepPurple, size: 21),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Warna Setiap Item (Hasil Ekstraksi Warna)',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Text(
              'Data ekstraksi warna per item tidak tersedia untuk riwayat ini.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
            )
          else
            SizedBox(
              height: 190,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 9),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final color = AppUtils.hexToColor(item.hex);
                  return Container(
                    width: 112,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7FD),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 76,
                            height: 70,
                            child: item.cropImageBytes.isNotEmpty
                                ? Image.memory(
                                    item.cropImageBytes,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    color: color,
                                    child: const Icon(
                                      Icons.checkroom_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.item,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          item.colorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 9.5,
                          ),
                        ),
                        Text(
                          'Conf: ${(item.confidence * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 8.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: double.infinity,
                          height: 19,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: AppTheme.cardBorder),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.hex.toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Decision Tree
  // ---------------------------------------------------------------------------
  Widget _buildDecisionTreeSection() {
    final dt = controller.dtResult.value;
    final dtLabel = dt['label'] as int? ?? 0;
    final dtPath = ((dt['path'] as List?) ?? []).take(3).toList();
    final isDtRec = dtLabel == 1;
    final resultColor = isDtRec ? AppTheme.success : AppTheme.accentWarm;

    final children = <Widget>[
      const SizedBox(height: 12),
      _flowNode(
        'Fitur: Undertone, RGB, H, S, V',
        bg: const Color(0xFFFFF1D6),
        border: const Color(0xFFF5D9A0),
        icon: Icons.palette_outlined,
      ),
    ];

    if (dtPath.isEmpty) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
            'Memuat jejak aturan...',
            style: TextStyle(color: AppTheme.textLight, fontSize: 11),
          ),
        ),
      );
    }

    for (final raw in dtPath) {
      final step = raw as Map;
      final goesLeft = step['goes'] == 'left';
      final thresh = (step['threshold'] as num).toStringAsFixed(2);
      final val = (step['value'] as num).toStringAsFixed(2);

      children.add(_flowArrow(goesLeft ? 'Ya' : 'Tidak'));
      children.add(
        _flowNode(
          '${step['feature']} Ã¢â€°Â¤ $thresh ?',
          bg: AppTheme.primaryGradientStart.withOpacity(0.10),
          border: AppTheme.primaryGradientStart.withOpacity(0.45),
          sub: 'nilai Anda: $val',
          mono: true,
        ),
      );
    }

    children.add(_flowArrow('Hasil'));
    children.add(
      _flowNode(
        isDtRec ? 'Direkomendasikan' : 'Tidak direkomendasikan',
        bg: resultColor.withOpacity(0.14),
        border: resultColor.withOpacity(0.5),
        icon: isDtRec ? Icons.check_circle_rounded : Icons.info_outline_rounded,
        iconColor: resultColor,
        textColor: resultColor,
        bold: true,
      ),
    );

    return _CollapsibleCard(
      icon: Icons.account_tree_outlined,
      iconColor: Colors.purple,
      title: '1. Decision Tree (Klasifikasi Berbasis Aturan)',
      initiallyExpanded: true,
      child: Column(children: children),
    );
  }

  Widget _flowNode(
    String text, {
    required Color bg,
    required Color border,
    IconData? icon,
    Color? iconColor,
    Color? textColor,
    String? sub,
    bool mono = false,
    bool bold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: iconColor ?? AppTheme.textNavy),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor ?? AppTheme.textNavy,
                    fontSize: 11.5,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                    fontFamily: mono ? 'monospace' : null,
                  ),
                ),
              ),
            ],
          ),
          if (sub != null)
            Text(
              sub,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 9.5),
            ),
        ],
      ),
    );
  }

  Widget _flowArrow(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          Container(width: 2, height: 8, color: _deepPurple),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
            decoration: BoxDecoration(
              color: AppTheme.primaryGradientStart.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: _deepPurple,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(
            Icons.arrow_drop_down_rounded,
            color: _deepPurple,
            size: 20,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. KNN
  // ---------------------------------------------------------------------------
  Widget _buildKnnSection() {
    final knn = controller.knnResult.value;
    final knnLabel = knn['label'] as int? ?? 0;
    final isKnnRec = knnLabel == 1;
    final neighbors = (knn['neighbors'] as List?) ?? [];

    const headStyle = TextStyle(
      color: _deepPurple,
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );

    Widget cell(Widget w) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: w,
    );

    return _CollapsibleCard(
      icon: Icons.hub_outlined,
      iconColor: Colors.blue,
      title: '2. K-Nearest Neighbors (KNN, k=5)',
      trailing: _statusPill(isKnnRec),
      initiallyExpanded: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Table(
          columnWidths: const {
            0: FixedColumnWidth(26),
            1: FlexColumnWidth(3.4),
            2: FlexColumnWidth(1.4),
            3: FlexColumnWidth(1.6),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: BoxDecoration(
                color: AppTheme.primaryGradientStart.withOpacity(0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              children: [
                cell(const Text('#', style: headStyle)),
                cell(const Text('Tetangga Terdekat', style: headStyle)),
                cell(const Text('Jarak', style: headStyle)),
                cell(const Text('Kelas', style: headStyle)),
              ],
            ),
            ...neighbors.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final n = Map<String, dynamic>.from(entry.value as Map);
              final name = n['name']?.toString() ?? 'Warna';
              final hex = n['hex']?.toString() ?? '#888888';
              final dist = (n['distance'] as num?)?.toStringAsFixed(3) ?? '-';
              final isRec = (n['label'] as int?) == 1;

              return TableRow(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppTheme.cardBorder, width: 0.6),
                  ),
                ),
                children: [
                  cell(
                    Text(
                      '$idx',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                  cell(
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppUtils.hexToColor(hex),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.cardBorder,
                              width: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '$name ($hex)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textNavy,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  cell(
                    Text(
                      dist,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  cell(
                    Text(
                      isRec ? 'Cocok' : 'Tidak',
                      style: TextStyle(
                        color: isRec ? _deepPurple : AppTheme.accentWarm,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(bool rec) {
    final c = rec ? AppTheme.success : AppTheme.accentWarm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        rec ? 'Cocok' : 'Tidak cocok',
        style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Perbandingan Model
  // ---------------------------------------------------------------------------
  Widget _buildModelComparisonSection() {
    final comps = controller.modelComparisons;
    final Map<String, dynamic> dtComp = comps.firstWhere(
      (c) => c['model'] == 'Decision Tree',
      orElse: () => <String, dynamic>{
        'accuracy': 0.0,
        'precision': 0.0,
        'recall': 0.0,
        'f1': 0.0,
      },
    );
    final Map<String, dynamic> knnComp = comps.firstWhere(
      (c) => c['model'] == 'KNN',
      orElse: () => <String, dynamic>{
        'accuracy': 0.0,
        'precision': 0.0,
        'recall': 0.0,
        'f1': 0.0,
      },
    );

    double v(Map<String, dynamic> m, String k, double d) =>
        (m[k] as num?)?.toDouble() ?? d;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: _deepPurple, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '3. Perbandingan Model',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _legendDot(const Color(0xFFC5A8E6), 'Decision Tree'),
              const SizedBox(width: 8),
              _legendDot(_deepPurple, 'KNN'),
            ],
          ),
          const SizedBox(height: 12),
          _metricBar(
            'Accuracy',
            v(dtComp, 'accuracy', 0.0),
            v(knnComp, 'accuracy', 0.0),
          ),
          _metricBar(
            'Precision',
            v(dtComp, 'precision', 0.0),
            v(knnComp, 'precision', 0.0),
          ),
          _metricBar(
            'Recall',
            v(dtComp, 'recall', 0.0),
            v(knnComp, 'recall', 0.0),
          ),
          _metricBar('F1-score', v(dtComp, 'f1', 0.0), v(knnComp, 'f1', 0.0)),
          const SizedBox(height: 4),
          const Text(
            '*Evaluasi menggunakan seluruh 51 data testing berlabel aktual. Metrik menunjukkan performa model pada dataset pengujian, bukan tingkat keyakinan prediksi per gambar.',
            style: TextStyle(
              color: AppTheme.textLight,
              fontSize: 9.5,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AppTheme.textMuted, fontSize: 9.5),
        ),
      ],
    );
  }

  Widget _metricBar(String label, double dtVal, double knnVal) {
    Widget bar(double value, Color color) => ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 6,
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          backgroundColor: Colors.purple.withOpacity(0.07),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 66,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textNavy,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                bar(dtVal, const Color(0xFFC5A8E6)),
                const SizedBox(height: 3),
                bar(knnVal, _deepPurple),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  dtVal.toStringAsFixed(2),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                  ),
                ),
                Text(
                  knnVal.toStringAsFixed(2),
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Hasil Rekomendasi Akhir
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // 5. HASIL REKOMENDASI AKHIR - COLORFIT PALETTE
  // ---------------------------------------------------------------------------

  Widget _buildFinalRecommendationSection() {
    final prediction = controller.selectedResult.value;
    final isRecommended = (prediction['label'] as int? ?? 0) == 1;
    final colors = controller.palette.toList();

    final combinations = <List<Map<String, dynamic>>>[];

    for (int i = 0; i < colors.length; i += 5) {
      final finish = (i + 5).clamp(0, colors.length);
      combinations.add(colors.sublist(i, finish));
    }

    final statusColor = isRecommended ? AppTheme.success : AppTheme.accentWarm;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.cardBorder),
        boxShadow: [
          BoxShadow(
            color: _deepPurple.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryGradientStart, _deepPurple],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    '4. Hasil Rekomendasi Akhir',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    controller.bestModel.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'YOUR PERFECT COLOUR PALETTE BY ${controller.bestModel.value}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF3A1F66),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Personalized for ${controller.undertone.capitalizeFirst} undertone',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 18),

                if (combinations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Palet warna belum tersedia.',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  )
                else
                  ...combinations.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: _buildPaletteCombination(
                        entry.value,
                        entry.key + 1,
                      ),
                    );
                  }),

                const SizedBox(height: 3),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F3FC),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE9DDF5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.checkroom_rounded,
                        color: _deepPurple,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Hasil Klasifikasi AI',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isRecommended
                                  ? 'Outfit direkomendasikan!'
                                  : 'Gunakan alternatif kombinasi warna',
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isRecommended
                                  ? 'Berdasarkan hasil klasifikasi ${controller.bestModel.value}, kombinasi warna outfit kamu cocok untuk undertone ${controller.undertone.capitalizeFirst}. Gunakan warna-warna pada palet untuk menjaga tampilan tetap harmonis dan seimbang.'
                                  : 'Berdasarkan hasil klasifikasi ${controller.bestModel.value}, warna outfit saat ini belum menjadi kombinasi yang direkomendasikan untuk undertone ${controller.undertone.capitalizeFirst}. Coba alternatif warna dari palet berikut.',
                              style: const TextStyle(
                                color: AppTheme.textNavy,
                                fontSize: 10.5,
                                height: 1.45,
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
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Model terbaik berdasarkan evaluasi model yang sama-sama ditampilkan di atas
  // ---------------------------------------------------------------------------
  Widget _buildBestModelSection() {
    final selected = controller.bestModel.value;
    final selectedComp = controller.modelComparisons.firstWhere(
      (item) => item['model'] == selected,
      orElse: () => <String, dynamic>{},
    );
    final f1 = (selectedComp['f1'] as num?)?.toDouble();

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFD99A22),
              size: 25,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Perbandingan & Model Terbaik',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Model terbaik: $selected',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  f1 == null
                      ? '$selected digunakan untuk menghasilkan klasifikasi akhir dan palet warna.'
                      : '$selected memiliki F1-score ${(f1 * 100).toStringAsFixed(1)}% pada evaluasi yang ditampilkan, sehingga dipilih untuk menghasilkan rekomendasi akhir.',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Rekomendasi warna per item berdasarkan warna pada palet akhir
  // ---------------------------------------------------------------------------
  Widget _buildOutfitRecommendationSection() {
    final detectedItems = controller.detectionResult?.detectedItems ?? const [];
    final recommendedColors = controller.palette
        .where((color) => color['role']?.toString() != 'Outfit Base')
        .toList();

    return _CollapsibleCard(
      icon: Icons.checkroom_rounded,
      iconColor: _deepPurple,
      title: 'Rekomendasi Kombinasi Warna Outfit',
      subtitle:
          'Alternatif warna setiap item diambil dari Your Perfect Colour Palette.',
      initiallyExpanded: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          children: [
            if (detectedItems.isEmpty)
              const Text(
                'Rekomendasi per item membutuhkan data deteksi outfit dari VisiKom.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                  height: 1.4,
                ),
              )
            else if (recommendedColors.isEmpty)
              const Text(
                'Palet warna belum tersedia untuk membuat rekomendasi per item.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
              )
            else ...[
              ...detectedItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final first =
                    recommendedColors[(index * 2) % recommendedColors.length];
                final second =
                    recommendedColors[(index * 2 + 1) %
                        recommendedColors.length];
                final firstHex = first['hex']?.toString() ?? '#FFFFFF';
                final secondHex = second['hex']?.toString() ?? '#EEEEEE';

                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFAFF),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: SizedBox(
                          width: 48,
                          height: 52,
                          child: item.cropImageBytes.isNotEmpty
                              ? Image.memory(
                                  item.cropImageBytes,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: AppUtils.hexToColor(item.hex),
                                  child: const Icon(
                                    Icons.checkroom_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.item,
                              style: const TextStyle(
                                color: AppTheme.textNavy,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              runSpacing: 5,
                              children: [first, second].map((color) {
                                final hex =
                                    color['hex']?.toString() ?? '#FFFFFF';
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppUtils.hexToColor(
                                      hex,
                                    ).withOpacity(0.13),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${color['name'] ?? 'Warna'} ($hex)',
                                    style: const TextStyle(
                                      color: AppTheme.textNavy,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5EFFB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Saran AI: pilih satu atau dua warna alternatif di atas untuk setiap item. Seluruh warna berasal dari palet yang disesuaikan dengan undertone dan hasil klasifikasi.',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 10,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Satu kombinasi berisi maksimal lima warna.
  Widget _buildPaletteCombination(
    List<Map<String, dynamic>> colors,
    int number,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFAFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9E0F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.palette_outlined, color: _deepPurple, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'COLOR COMBINATION ${number.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${colors.length} COLORS',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: colors.map((item) {
              return Expanded(child: _buildPaletteSwatch(item));
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Swatch warna dengan nama dan HEX.
  Widget _buildPaletteSwatch(Map<String, dynamic> item) {
    final hex = item['hex']?.toString() ?? '#FFFFFF';
    final name = item['name']?.toString() ?? 'Warna';
    final color = AppUtils.hexToColor(hex);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 0.72,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.cardBorder, width: 0.8),
              ),
            ),
          ),

          const SizedBox(height: 7),

          SizedBox(
            height: 27,
            child: Center(
              child: Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textNavy,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ),
          ),

          const SizedBox(height: 3),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              hex.toUpperCase(),
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 8,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Kartu yang bisa dibuka/ditutup
// -----------------------------------------------------------------------------
class _CollapsibleCard extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final bool initiallyExpanded;

  const _CollapsibleCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.initiallyExpanded = true,
  });

  @override
  State<_CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<_CollapsibleCard> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _open = !_open),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.icon, color: widget.iconColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 10.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.trailing != null) ...[
                  const SizedBox(width: 6),
                  widget.trailing!,
                ],
                Icon(
                  _open
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.textNavy,
                ),
              ],
            ),
          ),
          if (_open) widget.child,
        ],
      ),
    );
  }
}
