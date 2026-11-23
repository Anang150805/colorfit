import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/history_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/core/utils.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/routes/app_routes.dart';
import 'package:mobile/app/services/history_service.dart';
import 'package:mobile/app/widgets/app_card.dart';
import 'package:mobile/app/widgets/gradient_background.dart';
import 'package:mobile/app/widgets/undertone_chip.dart';

/// Halaman Riwayat Analisis ColorFit sesuai Mockup.
/// Menampilkan daftar kartu dengan foto/swatch, info warna, undertone chip, tanggal, dan filter.
class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Analisis'),
        automaticallyImplyLeading: false,
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // 1. Filter Chips (Semua, Warm, Cool, Neutral)
              _buildFilterBar(),
              const SizedBox(height: 8),

              // 2. Daftar Riwayat
              Expanded(
                child: Obx(() {
                  final list = controller.filteredHistories;
                  if (list.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = list[index];
                      return _buildHistoryCard(item);
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    final filters = ['Semua', 'Warm', 'Cool', 'Neutral'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Obx(() {
        final active = controller.selectedFilter.value;
        return Row(
          children: filters.map((f) {
            final isSelected = active.toLowerCase() == f.toLowerCase();
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: isSelected,
                onSelected: (_) => controller.setFilter(f),
                selectedColor: AppTheme.primaryGradientStart,
                backgroundColor: AppTheme.cardBg,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textNavy,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? AppTheme.primaryGradientStart : AppTheme.cardBorder,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }

  Widget _buildHistoryCard(HistoryItem item) {
    final color = AppUtils.hexToColor(item.detected.hex);
    final historyService = Get.find<HistoryService>();

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 28),
      ),
      confirmDismiss: (direction) async {
        return await Get.dialog<bool>(
          AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Hapus Riwayat?'),
            content: Text('Hapus analisis untuk warna "${item.detected.name}"?'),
            actions: [
              TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
                onPressed: () => Get.back(result: true),
                child: const Text('Hapus', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => controller.deleteHistory(item),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () {
          // Buka halaman rekomendasi AI dari data tersimpan tanpa analisis ulang
          Get.toNamed(Routes.AI_RECOMMENDATION, arguments: {'historyItem': item});
        },
        child: Row(
          children: [
            // Thumbnail Foto Lokal / Fallback Swatch
            FutureBuilder<String?>(
              future: historyService.getLocalImagePath(item.imageFileName),
              builder: (context, snapshot) {
                final path = snapshot.data;
                if (path != null && File(path).existsSync()) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(path),
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                    ),
                  );
                }
                return Container(
                  width: 58,
                  height: 58,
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
                );
              },
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          item.detected.name,
                          style: const TextStyle(
                            color: AppTheme.textNavy,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      UndertoneChip(undertone: item.undertone),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.detected.hex,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppUtils.formatDateTime(item.createdAt),
                        style: const TextStyle(color: AppTheme.textLight, fontSize: 11),
                      ),
                      if (item.ai != null)
                        Text(
                          item.ai!.isRecommended ? 'KNN: Cocok' : 'KNN: Kurang Cocok',
                          style: TextStyle(
                            color: item.ai!.isRecommended ? AppTheme.success : AppTheme.accentWarm,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryGradientStart.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 56,
                color: AppTheme.primaryGradientStart,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Riwayat',
              style: TextStyle(
                color: AppTheme.textNavy,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Riwayat hasil analisis pakaian Anda akan tersimpan rapi di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
