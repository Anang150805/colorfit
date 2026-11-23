import 'package:flutter/material.dart';
import 'package:mobile/app/core/theme.dart';

/// Logo ColorFit: Gantungan baju di dalam kotak ungu membulat dengan 5 kotak warna di bawahnya.
class ColorFitLogo extends StatelessWidget {
  final double size;

  const ColorFitLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGradientStart.withOpacity(0.4),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ikon Gantungan Baju
          Icon(
            Icons.checkroom_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
          // 5 Kotak Titik Palet Warna di Bawah
          Positioned(
            bottom: size * 0.14,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _colorDot(const Color(0xFFFFA07A), size),
                _colorDot(const Color(0xFFFFD700), size),
                _colorDot(const Color(0xFF98FB98), size),
                _colorDot(const Color(0xFF87CEFA), size),
                _colorDot(const Color(0xFFDDA0DD), size),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorDot(Color color, double parentSize) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: parentSize * 0.02),
      width: parentSize * 0.08,
      height: parentSize * 0.08,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(parentSize * 0.02),
      ),
    );
  }
}
