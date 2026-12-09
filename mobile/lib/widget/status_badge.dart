import 'package:flutter/material.dart';
import '../helper/app_colors.dart';

enum StatusTone { aman, waspada, bahaya, info, netral }

/// Label kecil berwarna untuk status (Aman, Waspada, Bahaya, dst).
class StatusBadge extends StatelessWidget {
  final String text;
  final StatusTone tone;
  const StatusBadge(this.text, {super.key, this.tone = StatusTone.netral});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      StatusTone.aman => (AppColors.aman, AppColors.amanBg),
      StatusTone.waspada => (AppColors.waspada, AppColors.waspadaBg),
      StatusTone.bahaya => (AppColors.bahaya, AppColors.bahayaBg),
      StatusTone.info => (AppColors.info, AppColors.infoBg),
      StatusTone.netral => (AppColors.muted, AppColors.field),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(text,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
