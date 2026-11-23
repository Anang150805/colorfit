import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile/app/controllers/scan_controller.dart';
import 'package:mobile/app/core/theme.dart';
import 'package:mobile/app/routes/app_routes.dart';

/// Halaman Scan Pindai Pakaian sesuai Mockup:
/// - Pratinjau kamera penuh
/// - Bingkai putus-putus bersudut membulat di tengah
/// - Teks "Arahkan pakaian ke dalam bingkai"
/// - Tombol Flash (kanan atas)
/// - Tombol Galeri (kiri bawah)
/// - Tombol Riwayat (kanan bawah)
/// - Tombol Shutter kamera bulat ungu di tengah
class ScanView extends GetView<ScanController> {
  const ScanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Obx(() {
          // Jika foto sudah diambil/dipilih, tampilkan layar konfirmasi/ROI crop
          if (controller.capturedBytesForRoi.value != null) {
            return _buildRoiCropScreen(context);
          }

          // State Error / Izin Ditolak
          if (controller.errorMessage.isNotEmpty) {
            return _buildErrorState();
          }

          // State Kamera Belum Siap
          if (!controller.isCameraInitialized.value || controller.cameraController == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text('Menyiapkan kamera...', style: TextStyle(color: Colors.white70)),
                ],
              ),
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Pratinjau Kamera Penuh
              Center(
                child: CameraPreview(controller.cameraController!),
              ),

              // 2. Bingkai Panduan Pakaian (Dotted rounded frame)
              _buildFrameOverlay(context),

              // 3. Tombol Bar Atas (Kembali & Flash)
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.black45,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                    ),
                    Obx(() {
                      final isOn = controller.isFlashOn.value;
                      return CircleAvatar(
                        backgroundColor: isOn ? AppTheme.primaryGradientStart : Colors.black45,
                        child: IconButton(
                          icon: Icon(
                            isOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                            color: Colors.white,
                          ),
                          onPressed: controller.toggleFlash,
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // 4. Tombol Kontrol Bawah (Galeri, Shutter, Riwayat)
              Positioned(
                bottom: 24,
                left: 20,
                right: 20,
                child: _buildBottomControls(),
              ),

              // 5. Loading Overlay saat memproses
              if (controller.isProcessing.value)
                Container(
                  color: Colors.black87,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppTheme.primaryGradientStart),
                        SizedBox(height: 20),
                        Text(
                          'Memproses gambar on-device...',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Menjalankan segmentasi & ekstraksi warna...',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildFrameOverlay(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth * 0.76;
        final boxH = constraints.maxHeight * 0.52;

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: boxW,
                height: boxH,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.85),
                    width: 2.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.checkroom_rounded,
                    size: 48,
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Arahkan pakaian ke dalam bingkai',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        // Tombol Galeri
        _controlButton(
          icon: Icons.image_outlined,
          label: 'Galeri',
          onTap: controller.pickFromGallery,
        ),

        // Tombol Shutter Utama Bulat
        GestureDetector(
          onTap: controller.takePicture,
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            padding: const EdgeInsets.all(4),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.primaryGradient,
              ),
              child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 36),
            ),
          ),
        ),

        // Tombol Riwayat
        _controlButton(
          icon: Icons.history_rounded,
          label: 'Riwayat',
          onTap: () => Get.toNamed(Routes.MAIN),
        ),
      ],
    );
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24, width: 1.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  /// Layar Konfirmasi & Pemilih ROI Sederhana (Interactive Box)
  Widget _buildRoiCropScreen(BuildContext context) {
    final bytes = controller.capturedBytesForRoi.value!;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.memory(bytes, fit: BoxFit.contain),

        // Overlay gelap dengan bingkai tengah sebagai default ROI
        Container(color: Colors.black38),

        Center(
          child: Container(
            width: 260,
            height: 320,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.primaryGradientStart, width: 3),
            ),
            child: const Center(
              child: Text(
                'Area Analisis Pakaian',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ),
        ),

        // Bar Navigasi Bawah untuk ROI
        Positioned(
          bottom: 24,
          left: 20,
          right: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: controller.cancelRoi,
                      child: const Text('Ambil Ulang'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGradientStart,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => controller.processImage(), // Lewati ROI / pakai area tengah
                      child: const Text('Gunakan Foto'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (controller.isProcessing.value)
          Container(
            color: Colors.black87,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryGradientStart),
                  SizedBox(height: 20),
                  Text(
                    'Memproses gambar...',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 64),
            const SizedBox(height: 16),
            Text(
              controller.errorMessage.value,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGradientStart,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: controller.initCamera,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
