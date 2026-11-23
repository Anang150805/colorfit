import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile/app/core/theme.dart';

/// Utilitas pendukung format warna, tanggal, dan teks.
class AppUtils {
  /// Mengonversi kode HEX string (#RRGGBB) ke Flutter Color.
  static Color hexToColor(String hexCode) {
    String cleanHex = hexCode.replaceAll('#', '').trim();
    if (cleanHex.length == 6) {
      cleanHex = 'FF$cleanHex';
    } else if (cleanHex.length != 8) {
      return Colors.grey;
    }
    final int? val = int.tryParse(cleanHex, radix: 16);
    return Color(val ?? 0xFF888888);
  }

  /// Mengonversi Color ke string HEX (#RRGGBB).
  static String colorToHex(Color color) {
    final int r = (color.r * 255.0).round().clamp(0, 255);
    final int g = (color.g * 255.0).round().clamp(0, 255);
    final int b = (color.b * 255.0).round().clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${g.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${b.toRadixString(16).padLeft(2, '0').toUpperCase()}';
  }

  /// Format tanggal ramah bahasa Indonesia.
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dateTime);
  }

  /// Warna representasi undertone.
  static Color getUndertoneColor(String undertone) {
    switch (undertone.toLowerCase()) {
      case 'warm':
        return AppTheme.accentWarm;
      case 'cool':
        return AppTheme.accentCool;
      case 'neutral':
      default:
        return AppTheme.accentNeutral;
    }
  }

  /// Nama tampilan undertone dalam bahasa Indonesia.
  static String getUndertoneLabel(String undertone) {
    switch (undertone.toLowerCase()) {
      case 'warm':
        return 'Warm Undertone';
      case 'cool':
        return 'Cool Undertone';
      case 'neutral':
      default:
        return 'Neutral Undertone';
    }
  }
}
