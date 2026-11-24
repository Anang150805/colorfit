import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/app/core/constants.dart';
import 'package:mobile/app/models/user_model.dart';

/// Service Autentikasi Pengguna menggunakan Firebase Authentication.
/// Mengelola sesi login, pendaftaran akun, reset password, dan sinkronisasi
/// dokumen profil pengguna di Firestore (`users/{uid}`).
class AuthService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SharedPreferences _prefs = Get.find<SharedPreferences>();

  // State reaktif pengguna aktif
  final Rx<User?> firebaseUser = Rx<User?>(null);
  final Rx<UserModel?> userProfile = Rx<UserModel?>(null);
  final RxBool isLoading = false.obs;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSubscription;

  @override
  void onInit() {
    super.onInit();
    // Dengarkan perubahan status login
    _authSubscription = _auth.authStateChanges().listen(_handleAuthStateChanged);
  }

  void _handleAuthStateChanged(User? user) {
    firebaseUser.value = user;
    if (user != null) {
      _listenUserProfile(user.uid);
    } else {
      _userDocSubscription?.cancel();
      userProfile.value = null;
    }
  }

  /// Memantau dokumen profil users/{uid} secara real-time
  void _listenUserProfile(String uid) {
    _userDocSubscription?.cancel();
    _userDocSubscription = _firestore.collection(AppConstants.colUsers).doc(uid).snapshots().listen((doc) {
      if (doc.exists && doc.data() != null) {
        userProfile.value = UserModel.fromMap(doc.data()!, uid);
        // Simpan undertone ke local cache SharedPreferences
        _prefs.setString(AppConstants.keyUndertone, userProfile.value!.undertone);
      }
    }, onError: (e) {
      debugPrint('[AuthService] Error memantau user profile: $e');
    });
  }

  bool get isLoggedIn => firebaseUser.value != null;
  String? get currentUid => firebaseUser.value?.uid;
  String get userDisplayName => userProfile.value?.name ?? firebaseUser.value?.displayName ?? 'Pengguna';
  String get userUndertone => userProfile.value?.undertone ?? _prefs.getString(AppConstants.keyUndertone) ?? 'warm';

  /// 1. Registrasi Akun Baru
  /// FIX: setelah akun dibuat dan profil tersimpan, user DIKELUARKAN lagi
  /// (Firebase otomatis login setelah createUser) supaya harus login manual.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      isLoading.value = true;
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = cred.user;
      if (user != null) {
        // Update display name di FirebaseAuth
        await user.updateDisplayName(name.trim());

        // Default undertone dari cache lokal atau 'warm'
        final defaultUndertone = _prefs.getString(AppConstants.keyUndertone) ?? AppConstants.undertoneWarm;

        // Simpan dokumen profil ke Firestore (harus sebelum signOut agar lolos rules)
        final newUser = UserModel(
          uid: user.uid,
          name: name.trim(),
          email: email.trim(),
          undertone: defaultUndertone,
          createdAt: DateTime.now(),
        );

        await _firestore.collection(AppConstants.colUsers).doc(user.uid).set(newUser.toMap());
        debugPrint('[AuthService] Akun & profil dibuat untuk uid=${user.uid}');

        // FIX: keluar dulu agar tidak otomatis masuk ke Beranda
        await _auth.signOut();
        userProfile.value = null;
      }
    } on FirebaseAuthException catch (e) {
      throw _translateAuthException(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// 2. Masuk / Login
  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      isLoading.value = true;
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _translateAuthException(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// 3. Lupa Password / Reset Password
  Future<void> sendPasswordReset(String email) async {
    try {
      isLoading.value = true;
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _translateAuthException(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// 4. Perbarui Undertone Pengguna
  Future<void> updateUndertone(String undertone) async {
    // 1. Simpan ke local cache selalu
    await _prefs.setString(AppConstants.keyUndertone, undertone);

    // 2. Jika user login, sinkronkan ke Firestore
    final uid = currentUid;
    if (uid != null) {
      try {
        await _firestore.collection(AppConstants.colUsers).doc(uid).set(
          {'undertone': undertone, 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
        if (userProfile.value != null) {
          userProfile.value = userProfile.value!.copyWith(undertone: undertone);
        }
      } catch (e) {
        debugPrint('[AuthService] Gagal update undertone ke Firestore: $e');
      }
    }
  }

  /// 5. Keluar / Logout
  Future<void> logout() async {
    try {
      isLoading.value = true;
      await _auth.signOut();
      userProfile.value = null;
    } finally {
      isLoading.value = false;
    }
  }

  /// Penerjemah Exception Firebase ke Bahasa Indonesia yang Ramah
  String _translateAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun dengan email tersebut tidak ditemukan.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi yang Anda masukkan salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan gunakan email lain atau masuk.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'network-request-failed':
        return 'Gagal terhubung ke jaringan. Periksa koneksi internet Anda.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan tunggu beberapa saat lagi.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    _userDocSubscription?.cancel();
    super.onClose();
  }
}