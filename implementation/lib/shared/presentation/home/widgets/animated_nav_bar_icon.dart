// Shared animated nav bar icon utilities limited to the explicit operations below; no remote
// or persistence workflow is implied.
//
import 'package:material_ui/material_ui.dart';

/// Shared animated nav bar icon utilities limited to the explicit operations below; no
/// remote or persistence workflow is implied.
class AnimatedNavBarIcon extends StatelessWidget {
  /// Creates AnimatedNavBarIcon from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  const AnimatedNavBarIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.size,
    required this.duration,
  });

  /// Retained icon component of this animated nav bar icon value.
  final IconData icon;

  /// Retained color component of this animated nav bar icon value.
  final Color color;

  /// Retained size component of this animated nav bar icon value.
  final double size;

  /// Retained duration component of this animated nav bar icon value.
  final Duration duration;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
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
