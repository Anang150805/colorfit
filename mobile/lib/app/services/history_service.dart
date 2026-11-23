import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mobile/app/core/constants.dart';
import 'package:mobile/app/models/history_item.dart';
import 'package:mobile/app/services/auth_service.dart';

/// Service Riwayat Pemindaian Pakaian.
/// Data terstruktur disimpan di Firestore: `users/{uid}/histories/{id}`
/// Foto asli HANYA disimpan secara lokal di folder `history_images/` pada storage perangkat.
class HistoryService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = Get.find<AuthService>();

  final RxList<HistoryItem> histories = <HistoryItem>[].obs;
  final RxBool isLoading = false.obs;

  /// Folder lokal untuk menyimpan foto hasil jepretan kamera
  Future<Directory> get _localImageDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final imgDir = Directory('${appDir.path}/${AppConstants.historyImagesDir}');
    if (!await imgDir.exists()) {
      await imgDir.create(recursive: true);
    }
    return imgDir;
  }

  /// Simpan bytes foto lokal dan kembalikan nama file uniknya
  Future<String> saveLocalImage(Uint8List bytes) async {
    final dir = await _localImageDir;
    final fileName = 'colorfit_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);
    return fileName;
  }

  /// Dapatkan path lengkap file foto lokal jika ada
  Future<String?> getLocalImagePath(String? fileName) async {
    if (fileName == null || fileName.isEmpty) return null;
    final dir = await _localImageDir;
    final file = File('${dir.path}/$fileName');
    if (await file.exists()) {
      return file.path;
    }
    return null;
  }

  CollectionReference<Map<String, dynamic>>? get _userHistoriesRef {
    final uid = _authService.currentUid;
    if (uid == null) return null;
    return _firestore
        .collection(AppConstants.colUsers)
        .doc(uid)
        .collection(AppConstants.colHistories);
  }

  /// 1. Tambah Riwayat Baru
  Future<void> addHistory(HistoryItem item) async {
    // Tambah ke memori lokal reaktif terlebih dahulu
    histories.insert(0, item);

    final ref = _userHistoriesRef;
    if (ref != null) {
      try {
        await ref.add(item.toMap(useServerTimestamp: true));
      } catch (e) {
        debugPrint('[HistoryService] Gagal simpan ke Firestore: $e');
      }
    }
  }

  /// 2. Dengarkan Stream Riwayat (Real-time)
  Stream<List<HistoryItem>> streamHistories() {
    final ref = _userHistoriesRef;
    if (ref == null) {
      return Stream.value(histories.toList());
    }

    return ref
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => HistoryItem.fromMap(doc.data(), doc.id))
          .toList();
      histories.assignAll(list);
      return list;
    });
  }

  /// 3. Hapus Satu Riwayat (termasuk foto lokalnya)
  Future<void> deleteHistory(HistoryItem item) async {
    histories.removeWhere((h) => h.id == item.id);

    // Hapus foto lokal jika ada
    if (item.imageFileName != null) {
      try {
        final path = await getLocalImagePath(item.imageFileName);
        if (path != null) {
          final f = File(path);
          if (await f.exists()) await f.delete();
        }
      } catch (e) {
        debugPrint('[HistoryService] Gagal hapus foto lokal: $e');
      }
    }

    final ref = _userHistoriesRef;
    if (ref != null && item.id.isNotEmpty) {
      try {
        await ref.doc(item.id).delete();
      } catch (e) {
        debugPrint('[HistoryService] Gagal hapus dari Firestore: $e');
      }
    }
  }

  /// 4. Hapus Semua Riwayat (Clear all)
  Future<void> clearAllHistories() async {
    final currentList = List<HistoryItem>.from(histories);
    histories.clear();

    // Hapus seluruh foto lokal
    for (final item in currentList) {
      if (item.imageFileName != null) {
        try {
          final path = await getLocalImagePath(item.imageFileName);
          if (path != null) {
            final f = File(path);
            if (await f.exists()) await f.delete();
          }
        } catch (_) {}
      }
    }

    final ref = _userHistoriesRef;
    if (ref != null) {
      try {
        final snapshot = await ref.get();
        final batch = _firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      } catch (e) {
        debugPrint('[HistoryService] Gagal clear semua riwayat: $e');
      }
    }
  }
}
