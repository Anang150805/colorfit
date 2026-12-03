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
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppTheme.textNavy, size: 24),
          onPressed: () => Get.back(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.spa_rounded,
                    color: AppTheme.primaryGradientStart, size: 20),
                SizedBox(width: 4),
                Text('ColorFit',
                    style: TextStyle(
                        color: AppTheme.primaryGradientStart,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ],
            ),
            SizedBox(height: 2),
            Text('AI Fashion Intelligence Dashboard',
                style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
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
                        const Icon(Icons.cloud_off_rounded,
                            color: Colors.orange, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(msg,
                              style: const TextStyle(
                                  color: Colors.orange, fontSize: 12)),
                        ),
                        TextButton(
                          onPressed: controller.retrySave,
                          child: const Text('Coba Lagi',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                }),
                Obx(() => controller.isLoading.value
                    ? const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: LinearProgressIndicator(minHeight: 3),
                      )
                    : const SizedBox.shrink()),
                Obx(() => _buildSummaryHeaderCard()),
                const SizedBox(height: 12),
                _buildPreprocessingSection(),
                const SizedBox(height: 12),
                Obx(() => _buildDecisionTreeSection()),
                const SizedBox(height: 12),
                Obx(() => _buildKnnSection()),
                const SizedBox(height: 12),
                Obx(() => _buildModelComparisonSection()),
                const SizedBox(height: 14),
                Obx(() => _buildFinalRecommendationSection()),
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
  // Ringkasan
  // ---------------------------------------------------------------------------
  Widget _buildSummaryHeaderCard() {
    final color = AppUtils.hexToColor(controller.colorHex);
    final localPath = controller.localImagePath.value;

    Widget photo;
    if (controller.originalImageBytes != null) {
      photo = ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.memory(controller.originalImageBytes!,
            width: 76, height: 76, fit: BoxFit.cover),
      );
    } else if (localPath.isNotEmpty && File(localPath).existsSync()) {
      photo = ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(File(localPath),
            width: 76, height: 76, fit: BoxFit.cover),
      );
    } else {
      photo = Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: AppTheme.primaryGradientStart.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.checkroom_rounded,
            color: AppTheme.primaryGradientStart, size: 32),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          photo,
          const SizedBox(width: 10),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                    color: color.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
              width: 1,
              height: 72,
              color: AppTheme.cardBorder.withOpacity(0.8)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summaryParam(
                    'Undertone', controller.undertone.capitalizeFirst ?? ''),
                _summaryParam('Warna', controller.colorName),
                _summaryParam('HEX', controller.colorHex.toUpperCase()),
                _summaryParam('RGB',
                    '(${controller.rgb[0]}, ${controller.rgb[1]}, ${controller.rgb[2]})'),
                _summaryParam('HSV',
                    '(${controller.hsv[0].toStringAsFixed(0)}°, ${controller.hsv[1].toStringAsFixed(0)}%, ${controller.hsv[2].toStringAsFixed(0)}%)'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryParam(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Text(label,
                style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
          ),
          const Text(': ',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  color: AppTheme.textNavy,
                  fontSize: 11,
                  fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. AI Preprocessing
  // ---------------------------------------------------------------------------
  Widget _buildPreprocessingSection() {
    return _CollapsibleCard(
      icon: Icons.science_outlined,
      iconColor: AppTheme.primaryGradientStart,
      title: '1. AI Preprocessing',
      subtitle:
          'Proses pra-pemrosesan citra: resize, noise reduction, filtering, sharpening, segmentasi pakaian, dan YOLO Pose.',
      initiallyExpanded: false,
      child: const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Text(
          'Seluruh proses berjalan on-device sesuai pipeline Colab V15.4: resize gambar kerja, noise reduction (median blur), filtering (bilateral filter), penajaman (sharpening), segmentasi masker item pakaian, diagnostik warna (K-Means pada piksel asli), estimasi tinggi badan, serta deteksi 17 keypoints YOLO Pose.',
          style:
              TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.4),
        ),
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
      children.add(const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Text('Memuat jejak aturan...',
            style: TextStyle(color: AppTheme.textLight, fontSize: 11)),
      ));
    }

    for (final raw in dtPath) {
      final step = raw as Map;
      final goesLeft = step['goes'] == 'left';
      final thresh = (step['threshold'] as num).toStringAsFixed(2);
      final val = (step['value'] as num).toStringAsFixed(2);

      children.add(_flowArrow(goesLeft ? 'Ya' : 'Tidak'));
      children.add(_flowNode(
        '${step['feature']} ≤ $thresh ?',
        bg: AppTheme.primaryGradientStart.withOpacity(0.10),
        border: AppTheme.primaryGradientStart.withOpacity(0.45),
        sub: 'nilai Anda: $val',
        mono: true,
      ));
    }

    children.add(_flowArrow('Hasil'));
    children.add(_flowNode(
      isDtRec ? 'Direkomendasikan' : 'Tidak direkomendasikan',
      bg: resultColor.withOpacity(0.14),
      border: resultColor.withOpacity(0.5),
      icon: isDtRec ? Icons.check_circle_rounded : Icons.info_outline_rounded,
      iconColor: resultColor,
      textColor: resultColor,
      bold: true,
    ));

    return _CollapsibleCard(
      icon: Icons.account_tree_outlined,
      iconColor: Colors.purple,
      title: '2. Decision Tree (Klasifikasi Berbasis Aturan)',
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
            Text(sub,
                style: const TextStyle(
                    color: AppTheme.textLight, fontSize: 9.5)),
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
            child: Text(label,
                style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
          ),
          const Icon(Icons.arrow_drop_down_rounded,
              color: _deepPurple, size: 20),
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
        color: _deepPurple, fontSize: 10.5, fontWeight: FontWeight.w800);

    Widget cell(Widget w) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: w);

    return _CollapsibleCard(
      icon: Icons.hub_outlined,
      iconColor: Colors.blue,
      title: '3. K-Nearest Neighbors (KNN, k=5)',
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
                      bottom:
                          BorderSide(color: AppTheme.cardBorder, width: 0.6)),
                ),
                children: [
                  cell(Text('$idx',
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 10.5))),
                  cell(Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppUtils.hexToColor(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppTheme.cardBorder, width: 0.8),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('$name ($hex)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppTheme.textNavy,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  )),
                  cell(Text(dist,
                      style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10.5,
                          fontFamily: 'monospace'))),
                  cell(Text(isRec ? 'Cocok' : 'Tidak',
                      style: TextStyle(
                        color: isRec ? _deepPurple : AppTheme.accentWarm,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ))),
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
      child: Text(rec ? 'Cocok' : 'Tidak cocok',
          style:
              TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Perbandingan Model
  // ---------------------------------------------------------------------------
  Widget _buildModelComparisonSection() {
    final comps = controller.modelComparisons;
    final Map<String, dynamic> dtComp = comps.firstWhere(
      (c) => c['model'] == 'Decision Tree',
      orElse: () => <String, dynamic>{'accuracy': 0.0, 'precision': 0.0, 'recall': 0.0, 'f1': 0.0},
    );
    final Map<String, dynamic> knnComp = comps.firstWhere(
      (c) => c['model'] == 'KNN',
      orElse: () => <String, dynamic>{'accuracy': 0.0, 'precision': 0.0, 'recall': 0.0, 'f1': 0.0},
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
              const Icon(Icons.bar_chart_rounded,
                  color: _deepPurple, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('4. Perbandingan Model',
                    style: TextStyle(
                        color: AppTheme.textNavy,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ),
              _legendDot(const Color(0xFFC5A8E6), 'Decision Tree'),
              const SizedBox(width: 8),
              _legendDot(_deepPurple, 'KNN'),
            ],
          ),
          const SizedBox(height: 12),
          _metricBar('Accuracy', v(dtComp, 'accuracy', 0.0),
              v(knnComp, 'accuracy', 0.0)),
          _metricBar('Precision', v(dtComp, 'precision', 0.0),
              v(knnComp, 'precision', 0.0)),
          _metricBar(
              'Recall', v(dtComp, 'recall', 0.0), v(knnComp, 'recall', 0.0)),
          _metricBar(
              'F1-score', v(dtComp, 'f1', 0.0), v(knnComp, 'f1', 0.0)),
          const SizedBox(height: 4),
          const Text(
            '*Evaluasi menggunakan 10 sampel data testing terdekat dengan input. Metrik merupakan evaluasi lokal, bukan tingkat keyakinan prediksi per gambar.',
            style: TextStyle(
                color: AppTheme.textLight,
                fontSize: 9.5,
                fontStyle: FontStyle.italic),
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
                color: c, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 9.5)),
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
            child: Text(label,
                style: const TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700)),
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
                Text(dtVal.toStringAsFixed(2),
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 10)),
                Text(knnVal.toStringAsFixed(2),
                    style: const TextStyle(
                        color: _deepPurple,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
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
  Widget _buildFinalRecommendationSection() {
    final prediction = controller.selectedResult.value;
    final isRecommended =
        (prediction['label'] as int? ?? 0) == 1;

    final neighbors = controller.bestModel.value == 'KNN'
        ? (prediction['neighbors'] as List?) ?? []
        : <dynamic>[];
    final palette = controller.palette.toList();

    final mainName = palette.isNotEmpty
        ? (palette.first['name']?.toString() ?? controller.colorName)
        : controller.colorName;

    final altHexes = <String>[];
    for (final raw in neighbors) {
      final n = Map<String, dynamic>.from(raw as Map);
      if ((n['label'] as int?) == 1) {
        final hex = n['hex']?.toString() ?? '';
        if (hex.isNotEmpty && !altHexes.contains(hex)) altHexes.add(hex);
      }
    }
    final alts = altHexes.take(4).toList();

    final statusColor = isRecommended ? AppTheme.success : AppTheme.accentWarm;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppTheme.primaryGradientStart, _deepPurple],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                SizedBox(width: 8),
                Text('5. Hasil Rekomendasi Akhir',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8FF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                const SizedBox(height: 4),
                Text('Your Perfect Colour Palette by ${controller.bestModel.value}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Color(0xFF3A1F66),
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                if (palette.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Palet belum tersedia.',
                        style: TextStyle(
                            color: AppTheme.textLight, fontSize: 11)),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: palette.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.92,
                    ),
                    itemBuilder: (context, index) =>
                        _paletteCard(palette[index]),
                  ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGradientStart.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppTheme.primaryGradientStart.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                            color: _deepPurple, shape: BoxShape.circle),
                        child: const Icon(Icons.checkroom_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: 'Prediksi utama: ',
                                style: const TextStyle(
                                    color: AppTheme.textNavy, fontSize: 11.5),
                                children: [
                                  TextSpan(
                                    text: mainName,
                                    style: const TextStyle(
                                        color: _deepPurple,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isRecommended
                                  ? 'Cocok untuk ${AppUtils.getUndertoneLabel(controller.undertone)}'
                                  : 'Kurang harmonis untuk ${AppUtils.getUndertoneLabel(controller.undertone)}, padukan dengan palet di atas',
                              style: TextStyle(
                                  color: isRecommended
                                      ? AppTheme.textNavy
                                      : statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  height: 1.25),
                            ),
                          ],
                        ),
                      ),
                      if (alts.isNotEmpty) ...[
                        Container(
                            width: 1,
                            height: 48,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: AppTheme.cardBorder),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Palet Alternatif (Opsional)',
                                  style: TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 9.5)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 5,
                                runSpacing: 5,
                                children: alts
                                    .map((h) => Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: AppUtils.hexToColor(h),
                                            borderRadius:
                                                BorderRadius.circular(7),
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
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


  Widget _paletteCard(Map<String, dynamic> p) {
    final hex = p['hex']?.toString() ?? '#FFFFFF';
    final color = AppUtils.hexToColor(hex);
    final role = p['role']?.toString() ?? '';
    final name = p['name']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.cardBorder.withOpacity(0.6),
                  width: 0.8,
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            role,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _deepPurple,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            hex.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 9,
              fontFamily: 'monospace',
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
                        child: Text(widget.title,
                            style: const TextStyle(
                                color: AppTheme.textNavy,
                                fontSize: 13,
                                fontWeight: FontWeight.w800)),
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(widget.subtitle!,
                            style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 10.5,
                                height: 1.3)),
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