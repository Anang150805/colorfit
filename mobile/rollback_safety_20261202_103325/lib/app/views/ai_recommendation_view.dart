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

  // Dashboard ringkasan hasil analisis outfit.
  Widget _buildSummaryHeaderCard() {
    final dr = controller.detectionResult;
    final items = dr?.detectedItems ?? [];
    final imageBytes = controller.originalImageBytes;
    final localPath = controller.localImagePath.value;

    Widget photo;

    if (imageBytes != null) {
      photo = Image.memory(
        imageBytes,
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
      );
    } else if (localPath.isNotEmpty && File(localPath).existsSync()) {
      photo = Image.file(
        File(localPath),
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
      );
    } else {
      photo = Container(
        height: 150,
        color: const Color(0xFFF1EAF8),
        child: const Center(
          child: Icon(Icons.checkroom_rounded, size: 52, color: _deepPurple),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _deepPurple.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: _deepPurple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HASIL ANALISIS OUTFIT',
                      style: TextStyle(
                        color: AppTheme.textNavy,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Computer Vision & AI Fashion Intelligence',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F7EF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'ANALYZED',
                  style: TextStyle(
                    color: Color(0xFF258451),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: SizedBox(width: double.infinity, height: 190, child: photo),
          ),

          const SizedBox(height: 13),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _dashboardInfoChip(
                Icons.person_outline_rounded,
                'Undertone: ${controller.undertone.capitalizeFirst}',
              ),
              _dashboardInfoChip(
                Icons.palette_outlined,
                'Warna utama: ${controller.colorName}',
              ),
              _dashboardInfoChip(
                Icons.auto_awesome_outlined,
                'Model: ${controller.bestModel.value}',
              ),
            ],
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'DETAIL WARNA UTAMA',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppUtils.hexToColor(controller.colorHex),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _dashboardValueCard('HEX', controller.colorHex.toUpperCase()),
              _dashboardValueCard(
                'RGB',
                '${controller.rgb[0]}, ${controller.rgb[1]}, ${controller.rgb[2]}',
              ),
              _dashboardValueCard(
                'HSV',
                '${controller.hsv[0].toStringAsFixed(0)}?, '
                    '${controller.hsv[1].toStringAsFixed(0)}%, '
                    '${controller.hsv[2].toStringAsFixed(0)}%',
              ),
              _dashboardValueCard(
                'DELTA E',
                controller.deltaE.toStringAsFixed(2),
              ),
            ],
          ),

          if (items.isNotEmpty) ...[
            const SizedBox(height: 17),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'ITEM OUTFIT TERDETEKSI',
                    style: TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '${items.length} ITEM',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map((item) {
              final itemColor = AppUtils.hexToColor(item.hex);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFAFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        item.cropImageBytes,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 48,
                          height: 48,
                          color: const Color(0xFFF1EAF8),
                          child: const Icon(Icons.checkroom_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: itemColor,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: AppTheme.cardBorder),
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
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.colorName} ? ${item.hex.toUpperCase()}',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${(item.confidence * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: _deepPurple,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'Detail item pakaian tersedia pada hasil deteksi aktif.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dashboardInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F0FA),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _deepPurple, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardValueCard(String label, String value) {
    return Container(
      constraints: const BoxConstraints(minWidth: 105),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F6FB),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textNavy,
              fontSize: 10,
              fontWeight: FontWeight.w800,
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
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textNavy,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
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

  // ---------------------------------------------------------------------------
  // 1. AI PREPROCESSING - VISUAL PIPELINE
  // ---------------------------------------------------------------------------
  Widget _buildPreprocessingSection() {
    final steps = controller.detectionResult?.processingSteps ?? [];

    return _CollapsibleCard(
      icon: Icons.memory_rounded,
      iconColor: _deepPurple,
      title: '1. AI Preprocessing',
      subtitle: 'Visualisasi tahapan pengolahan citra sebelum analisis AI.',
      initiallyExpanded: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'IMAGE PROCESSING PIPELINE',
                    style: TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Text(
                  '${steps.length} TAHAP',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),

            if (steps.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F6FB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Visual tahapan preprocessing tidak tersimpan pada data riwayat ini.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
              )
            else
              SizedBox(
                height: 143,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: steps.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final step = steps[index];
                    return Container(
                      width: 124,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCFAFF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                step.pngBytes,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFFF1EAF8),
                                  child: const Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: _deepPurple,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${index + 1}. ${step.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textNavy,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (step.subtitle.isNotEmpty)
                            Text(
                              step.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 8,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F0FA),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: _deepPurple,
                    size: 17,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Setiap tahap menampilkan hasil pemrosesan citra yang digunakan dalam pipeline Computer Vision ColorFit.',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDecisionTreeSection() {
    final dt = controller.dtResult.value;
    final isRecommended = (dt['label'] as int? ?? 0) == 1;
    final path = (dt['path'] as List?) ?? [];
    final resultColor = isRecommended ? AppTheme.success : AppTheme.accentWarm;

    final nodes = <Widget>[
      _flowNode(
        'INPUT DATA OUTFIT',
        bg: const Color(0xFFFFF3DE),
        border: const Color(0xFFEFD5A5),
        icon: Icons.palette_rounded,
        bold: true,
      ),
      const SizedBox(height: 8),
      _flowNode(
        'Undertone ? RGB ? HSV',
        bg: const Color(0xFFF3EDFC),
        border: const Color(0xFFE0D2F2),
        icon: Icons.analytics_outlined,
      ),
    ];

    for (int i = 0; i < path.length; i++) {
      final step = path[i] as Map;
      final goesLeft = step['goes'] == 'left';
      final threshold = (step['threshold'] as num?)?.toStringAsFixed(2) ?? '-';
      final value = (step['value'] as num?)?.toStringAsFixed(2) ?? '-';
      final feature = step['feature']?.toString() ?? 'Fitur';

      nodes.add(_flowArrow(goesLeft ? 'YA' : 'TIDAK'));

      nodes.add(
        _flowNode(
          '$feature ? $threshold ?',
          bg: const Color(0xFFF0E9FA),
          border: const Color(0xFFD8C4EF),
          icon: Icons.account_tree_outlined,
          sub: 'Nilai input: $value',
          mono: true,
          bold: true,
        ),
      );
    }

    nodes.add(_flowArrow('HASIL KLASIFIKASI'));

    nodes.add(
      _flowNode(
        isRecommended ? 'DIREKOMENDASIKAN' : 'TIDAK DIREKOMENDASIKAN',
        bg: resultColor.withOpacity(0.12),
        border: resultColor.withOpacity(0.45),
        icon: isRecommended
            ? Icons.check_circle_rounded
            : Icons.info_outline_rounded,
        iconColor: resultColor,
        textColor: resultColor,
        bold: true,
      ),
    );

    return _CollapsibleCard(
      icon: Icons.account_tree_rounded,
      iconColor: _deepPurple,
      title: '2. Decision Tree',
      subtitle: 'Visualisasi proses klasifikasi berbasis aturan',
      trailing: _statusPill(isRecommended),
      initiallyExpanded: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFCFAFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEAE0F4)),
        ),
        child: Column(children: nodes),
      ),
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
    final isRecommended = (knn['label'] as int? ?? 0) == 1;
    final neighbors = (knn['neighbors'] as List?) ?? [];

    double maxDistance = 0;
    for (final raw in neighbors) {
      final n = raw as Map;
      final d = (n['distance'] as num?)?.toDouble() ?? 0;
      if (d > maxDistance) maxDistance = d;
    }

    return _CollapsibleCard(
      icon: Icons.hub_rounded,
      iconColor: const Color(0xFF5275B9),
      title: '3. K-Nearest Neighbors',
      subtitle: 'Analisis kemiripan berdasarkan 5 tetangga terdekat',
      trailing: _statusPill(isRecommended),
      initiallyExpanded: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F0FA),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.near_me_rounded, color: _deepPurple, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nearest Neighbors',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textNavy,
                        ),
                      ),
                      Text(
                        '${neighbors.length} sampel tetangga ditemukan',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'K = 5',
                  style: TextStyle(
                    color: _deepPurple,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (neighbors.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Data tetangga belum tersedia.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
              ),
            )
          else
            ...neighbors.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final n = Map<String, dynamic>.from(entry.value as Map);

              final name = n['name']?.toString() ?? 'Warna';
              final hex = n['hex']?.toString() ?? '#888888';
              final distance = (n['distance'] as num?)?.toDouble() ?? 0.0;
              final isRec = (n['label'] as int?) == 1;

              final color = AppUtils.hexToColor(hex);
              final statusColor = isRec
                  ? AppTheme.success
                  : AppTheme.accentWarm;

              final progress = maxDistance > 0
                  ? (distance / maxDistance).clamp(0.0, 1.0)
                  : 0.0;

              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 27,
                      height: 27,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0E9FA),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          color: _deepPurple,
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Container(
                      width: 39,
                      height: 43,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            hex.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppTheme.textMuted,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 7),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: 1 - progress,
                              minHeight: 4,
                              backgroundColor: const Color(0xFFEDE8F3),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                _deepPurple,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 9),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          distance.toStringAsFixed(3),
                          style: const TextStyle(
                            fontSize: 10,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textNavy,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            isRec ? 'Cocok' : 'Tidak',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 5),

          const Text(
            'Semakin kecil nilai jarak, semakin mirip sampel dengan warna input.',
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

    Map<String, dynamic> findModel(String name) {
      for (final item in comps) {
        if (item['model'] == name) return item;
      }
      return <String, dynamic>{};
    }

    final dt = findModel('Decision Tree');
    final knn = findModel('KNN');

    double metric(Map<String, dynamic> data, String key) =>
        ((data[key] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);

    final metrics = [
      ('Accuracy', 'accuracy'),
      ('Precision', 'precision'),
      ('Recall', 'recall'),
      ('F1-Score', 'f1'),
    ];

    final dtBest = controller.bestModel.value == 'Decision Tree';
    final knnBest = controller.bestModel.value == 'KNN';

    Widget modelLegend(String name, Color color, bool selected) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                selected ? 'MODEL TERPILIH' : 'MODEL PEMBANDING',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget metricRow(String title, String key) {
      final a = metric(dt, key);
      final b = metric(knn, key);

      return Padding(
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'DT ${(a * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Color(0xFFAE8BD5),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  'KNN ${(b * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),

            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [
                  Expanded(
                    flex: (a * 1000).round().clamp(1, 1000),
                    child: Container(height: 9, color: const Color(0xFFC5A8E6)),
                  ),
                  Expanded(
                    flex: ((1 - a) * 1000).round().clamp(1, 1000),
                    child: Container(height: 9, color: const Color(0xFFF0EAF6)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 4),

            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [
                  Expanded(
                    flex: (b * 1000).round().clamp(1, 1000),
                    child: Container(height: 9, color: _deepPurple),
                  ),
                  Expanded(
                    flex: ((1 - b) * 1000).round().clamp(1, 1000),
                    child: Container(height: 9, color: const Color(0xFFF0EAF6)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: _deepPurple, size: 22),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  '4. Perbandingan Model AI',
                  style: TextStyle(
                    color: AppTheme.textNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Icon(
                Icons.analytics_outlined,
                color: _deepPurple,
                size: 19,
              ),
            ],
          ),

          const SizedBox(height: 6),

          const Text(
            'Evaluasi performa kedua algoritma klasifikasi.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 10),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              modelLegend('Decision Tree', const Color(0xFFAE8BD5), dtBest),
              const SizedBox(width: 9),
              modelLegend('KNN', _deepPurple, knnBest),
            ],
          ),

          const SizedBox(height: 20),

          if (comps.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Data evaluasi belum tersedia.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
              ),
            )
          else
            ...metrics.map((m) => metricRow(m.$1, m.$2)),

          const Divider(color: AppTheme.cardBorder),

          const SizedBox(height: 7),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F0FB),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: _deepPurple,
                  size: 22,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Model Terpilih',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 9,
                        ),
                      ),
                      Text(
                        controller.bestModel.value,
                        style: const TextStyle(
                          color: _deepPurple,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.success,
                  size: 20,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            '*Evaluasi menggunakan 10 sampel data testing terdekat. Metrik bukan tingkat keyakinan prediksi per gambar.',
            style: TextStyle(
              color: AppTheme.textLight,
              fontSize: 9,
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
                    '5. Hasil Rekomendasi Akhir',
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
                const Text(
                  'YOUR PERFECT COLOUR PALETTE',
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
                                  ? 'Warna direkomendasikan'
                                  : 'Gunakan alternatif kombinasi warna',
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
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
