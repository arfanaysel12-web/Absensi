import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class GradientAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final double fontSize;
  final List<Color>? colors;

  const GradientAvatar({
    super.key,
    required this.initials,
    this.size = 48,
    this.fontSize = 16,
    this.colors,
  });

  static const List<List<Color>> palettes = [
    [AppColors.blue600, AppColors.cyan500],
    [AppColors.navy700, AppColors.blue600],
    [AppColors.cyan500, AppColors.blue500],
    [AppColors.info, AppColors.cyan400],
  ];

  @override
  Widget build(BuildContext context) {
    final seed = initials.hashCode.abs() % palettes.length;
    final palette = colors ?? palettes[seed];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: palette),
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: palette.first.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
