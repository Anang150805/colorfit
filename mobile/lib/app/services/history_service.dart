import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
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

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _listeningUid;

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

  // ───────────────────────── Berlangganan Firestore ─────────────────────────

  /// FIX: mulai mendengarkan riwayat milik user yang sedang login.
  /// Dipanggil saat halaman Riwayat dibuka. Aman dipanggil berulang.
  void startListening() {
    final uid = _authService.currentUid;
    final ref = _userHistoriesRef;

    // Jika user berganti akun, bersihkan data akun sebelumnya
    if (_listeningUid != uid) {
      histories.clear();
    }

    _sub?.cancel();
    _sub = null;
    _listeningUid = uid;

    if (ref == null) {
      debugPrint('[HistoryService] Belum login (uid null), riwayat tidak dimuat.');
      return;
    }

    isLoading.value = true;
    _sub = ref.orderBy('createdAt', descending: true).snapshots().listen(
      (snapshot) {
        final list = <HistoryItem>[];
        for (final doc in snapshot.docs) {
          try {
            list.add(HistoryItem.fromMap(doc.data(), doc.id));
          } catch (e) {
            // Satu dokumen berformat aneh tidak boleh merusak seluruh daftar
            debugPrint('[HistoryService] Lewati dokumen ${doc.id}: $e');
          }
        }
        histories.assignAll(list);
        isLoading.value = false;
        debugPrint('[HistoryService] Riwayat dimuat: ${list.length} item.');
      },
      onError: (e) {
        isLoading.value = false;
        debugPrint('[HistoryService] Gagal membaca Firestore: $e');
      },
    );
  }

  /// Hentikan langganan dan kosongkan data lokal (panggil saat logout).
  void stopListening() {
    _sub?.cancel();
    _sub = null;
    _listeningUid = null;
    histories.clear();
  }

  /// Kompatibilitas: stream riwayat (tetap tersedia seperti sebelumnya).
  Stream<List<HistoryItem>> streamHistories() {
    final ref = _userHistoriesRef;
    if (ref == null) {
      return Stream.value(histories.toList());
    }

    return ref
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final list = <HistoryItem>[];
      for (final doc in snapshot.docs) {
        try {
          list.add(HistoryItem.fromMap(doc.data(), doc.id));
        } catch (e) {
          debugPrint('[HistoryService] Lewati dokumen ${doc.id}: $e');
        }
      }
      histories.assignAll(list);
      return list;
    });
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  // ───────────────────────────── Operasi data ───────────────────────────────

  /// 1. Tambah Riwayat Baru
  Future<void> addHistory(HistoryItem item) async {
    // Tampilkan langsung di memori; listener Firestore akan menyinkronkan
    histories.insert(0, item);

    final ref = _userHistoriesRef;
    if (ref != null) {
      try {
        await ref.add(item.toMap(useServerTimestamp: true));
        debugPrint('[HistoryService] Riwayat tersimpan ke Firestore.');
      } catch (e) {
        debugPrint('[HistoryService] Gagal simpan ke Firestore: $e');
        rethrow; // agar UI bisa menampilkan tombol "Coba Lagi"
      }
    } else {
      throw Exception('Belum login, riwayat tidak bisa disimpan ke cloud.');
    }
  }

  /// 3. Hapus Satu Riwayat (termasuk foto lokalnya)
  Future<void> deleteHistory(HistoryItem item) async {
    histories.removeWhere((h) => h.id == item.id);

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