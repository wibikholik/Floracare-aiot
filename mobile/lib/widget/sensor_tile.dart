import 'package:flutter/material.dart';
import '../helper/app_colors.dart';

/// Kotak nilai sensor: ikon, angka besar, dan keterangan.
class SensorTile extends StatelessWidget {
  final IconData icon;
  final double? value;
  final String unit;
  final String label;
  final Color color;

  const SensorTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.unit = '',
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(
            value == null ? '–' : '${value!.toStringAsFixed(1)}$unit',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      ),
    );
  }
}
