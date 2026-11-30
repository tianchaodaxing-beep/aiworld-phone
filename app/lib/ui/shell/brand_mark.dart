import 'package:flutter/material.dart';

import '../../state/app_info.dart';

/// The same AI世界 icon used by the Android launcher.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28, this.color, this.tile = false});

  final double size;
  final Color? color;
  final bool tile;
  static const aspect = 1.0;
  static const visualCentre = Offset(0.5, 0.5);
  static Offset opticalShift(double size) => Offset.zero;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/aiworld/launcher.png',
    width: size,
    height: size,
    semanticLabel: AppInfo.wordmark,
  );
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.height = 28,
    this.fontSize,
    this.label = AppInfo.wordmark,
    this.color,
    this.glyphColor,
  });

  final double height;
  final double? fontSize;
  final String label;
  final Color? color;
  final Color? glyphColor;

  static double wordInset(double size) => size + 6;

  @override
  Widget build(BuildContext context) {
    final size = fontSize ?? height;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size, color: glyphColor),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
