import 'package:flutter/material.dart';
import 'package:mobile/app/core/utils.dart';

/// Chip pill untuk menampilkan label undertone dengan warna aksen yang sesuai.
class UndertoneChip extends StatelessWidget {
  final String undertone;
  final bool isSelected;
  final VoidCallback? onTap;

  const UndertoneChip({
    super.key,
    required this.undertone,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppUtils.getUndertoneColor(undertone);
    final label = AppUtils.getUndertoneLabel(undertone);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.3),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
