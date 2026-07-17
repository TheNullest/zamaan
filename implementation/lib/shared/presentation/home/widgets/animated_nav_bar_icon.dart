import 'package:flutter/material.dart';

class AnimatedNavBarIcon extends StatelessWidget {
  const AnimatedNavBarIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.size,
    required this.duration,
  });

  final IconData icon;
  final Color color;
  final double size;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: Icon(icon, key: ValueKey(icon), color: color, size: size),
    );
  }
}
