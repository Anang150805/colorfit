/// Konstanta dan Konfigurasi Aplikasi ColorFit On-Device.
class AppConstants {
  // Opsi Undertone
  static const String undertoneWarm = 'warm';
  static const String undertoneCool = 'cool';
  static const String undertoneNeutral = 'neutral';

  // Kunci SharedPreferences
  static const String keyUndertone = 'colorfit_user_undertone';
  static const String keyFirstTime = 'colorfit_first_time';

  // Koleksi Firestore
  static const String colUsers = 'users';
  static const String colHistories = 'histories';

  // Folder Penyimpanan Foto Lokal
  static const String historyImagesDir = 'history_images';
}
