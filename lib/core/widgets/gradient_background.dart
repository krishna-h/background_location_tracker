import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Deep gradient with soft colored orbs, so the glass has something to blur.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final orbAlpha = dark ? 0.55 : 0.35;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? AppColors.darkBg : AppColors.lightBg,
        ),
      ),
      child: Stack(
        children: [
          _orb(
            top: -80,
            left: -60,
            size: 280,
            color: AppColors.violet,
            alpha: orbAlpha,
          ),
          _orb(
            top: 220,
            right: -100,
            size: 300,
            color: AppColors.cyan,
            alpha: orbAlpha * 0.7,
          ),
          _orb(
            bottom: -60,
            left: -40,
            size: 260,
            color: AppColors.pink,
            alpha: orbAlpha * 0.6,
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: const SizedBox.expand(),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _orb({
    double? top,
    double? left,
    double? right,
    double? bottom,
    required double size,
    required Color color,
    required double alpha,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: alpha),
        ),
      ),
    );
  }
}
