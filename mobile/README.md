# ColorFit Mobile — Panduan Aplikasi (On-Device)

Aplikasi Flutter untuk rekomendasi padu-padan warna pakaian berdasarkan undertone kulit. Seluruh pemrosesan Computer Vision (deteksi warna pakaian) dan AI Machine Learning (Decision Tree & KNN) berjalan secara **on-device** di smartphone tanpa ketergantungan server backend eksternal saat aplikasi dijalankan.

Firebase digunakan secara eksklusif untuk:
1. **Firebase Authentication**: Manajemen akun pengguna (Daftar, Masuk, Reset Kata Sandi via Email).
2. **Cloud Firestore**: Sinkronisasi profil pengguna (`users/{uid}`) dan riwayat pemindaian pakaian (`users/{uid}/histories/{id}`). Foto fisik disimpan secara lokal di storage HP (`history_images/`).

---

## Langkah Konfigurasi Firebase Console yang Wajib Dilakukan

Agar fitur autentikasi dan penyimpanan data cloud berfungsi penuh, lakukan langkah berikut di [Firebase Console](https://console.firebase.google.com/):

### 1. Aktifkan Autentikasi Email/Password
1. Buka project `colorfit-1cb7b` di Firebase Console.
2. Di menu navigasi samping, klik **Build** -> **Authentication**.
3. Buka tab **Sign-in method**.
4. Klik penyedia **Email/Password**.
5. Aktifkan toggle **Email/Password** (opsi Email link tidak perlu diaktifkan).
6. Klik **Save**.

### 2. Aturan Keamanan Cloud Firestore (Rules per-UID)
1. Di Firebase Console, buka **Build** -> **Firestore Database**.
2. Buka tab **Rules**.
3. Masukkan aturan keamanan berbasis kepemilikan akun (`request.auth.uid == userId`):

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Aturan untuk dokumen profil pengguna
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;

      // Aturan untuk sub-koleksi riwayat pemindaian pengguna
      match /histories/{historyId} {
        allow read, write: if request.auth != null && request.auth.uid == userId;
      }
    }
  }
}
```
4. Klik **Publish**.

> [!NOTE]
> Dengan aturan ini, data profil dan riwayat analisis setiap pengguna terisolasi aman dan hanya bisa dibaca/ditulis oleh pemilik akun yang bersangkutan.

---

## Struktur Folder `mobile/lib/`

```
mobile/lib/
├── firebase_options.dart            # Konfigurasi resmi FlutterFire
├── main.dart                        # Entry point, inisialisasi Firebase & GetX
└── app/
    ├── core/
    │   ├── constants.dart           # Opsi undertone, kunci prefs, nama koleksi
    │   ├── theme.dart               # Palet warna mockup, kartu radius 24, tombol gradasi ungu
    │   └── utils.dart               # Format hexToColor, format tanggal, nama undertone
    ├── models/
    │   ├── user_model.dart          # Model dokumen users/{uid}
    │   └── history_item.dart        # Model riwayat, DetectedColor, AiResult
    ├── services/
    │   ├── auth_service.dart        # FirebaseAuth email/pass + pesan error ramah
    │   └── history_service.dart     # Firestore histories + manajemen foto lokal
    ├── controllers/
    │   ├── splash_controller.dart   # Animasi titik & auto-routing
    │   ├── auth_controller.dart     # Logika form Login, Register, Lupa Password
    │   ├── main_controller.dart     # 4-tab Bottom Navigation shell
    │   ├── home_controller.dart     # State data beranda & analisis terakhir
    │   ├── undertone_controller.dart# Pilihan undertone & sinkronisasi
    │   └── profile_controller.dart  # Data profil, hapus riwayat, logout
    ├── views/
    │   ├── splash_view.dart         # Layar pembuka logo & slogan
    │   ├── login_view.dart          # Form masuk selaras mockup
    │   ├── register_view.dart       # Form daftar akun
    │   ├── forgot_password_view.dart# Form kirim email reset password
    │   ├── main_view.dart           # Shell BottomNav (Beranda, Analisis, Riwayat, Profil)
    │   ├── home_view.dart           # Beranda sesuai mockup
    │   ├── undertone_view.dart      # Kartu Warm, Cool, Neutral bercentang
    │   ├── history_view.dart        # Daftar riwayat + swatch/foto + geser hapus
    │   ├── profile_view.dart        # Info user, statistik, logout
    │   └── placeholders.dart        # Rute alur CV/AI (Scan, Deteksi, Rekomendasi)
    ├── widgets/
    │   ├── gradient_background.dart # Gradasi lembut lavender ke putih
    │   ├── primary_button.dart      # Tombol pil gradasi ungu (#8E5BC9 ke #6B3FA8)
    │   ├── app_card.dart            # Kartu putih radius 24 border ungu muda
    │   ├── section_header.dart      # Header teks navy
    │   ├── undertone_chip.dart      # Chip pill aksen undertone
    │   └── colorfit_logo.dart       # Logo gantungan baju + 5 titik palet
    ├── bindings/
    │   └── app_bindings.dart        # LazyPut GetX controller terpusat
    └── routes/
        ├── app_routes.dart          # Konstanta rute navigasi
        └── app_pages.dart           # Daftar GetPage rute
```

---

## Menjalankan Aplikasi

1. Ambil dependensi:
   ```bash
   flutter pub get
   ```
2. Analisis kode:
   ```bash
   flutter analyze
   ```
3. Build APK Debug:
   ```bash
   flutter build apk --debug
   ```
