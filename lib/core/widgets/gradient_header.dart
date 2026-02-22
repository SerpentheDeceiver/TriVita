import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class GradientHeader extends StatelessWidget {
  final Widget child;
  final List<Color>? gradientColors;
  final BorderRadiusGeometry? borderRadius;

  const GradientHeader({
    super.key,
    required this.child,
    this.gradientColors,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors ?? AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: borderRadius ??
            const BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
      ),
      child: child,
    );
  }
}
