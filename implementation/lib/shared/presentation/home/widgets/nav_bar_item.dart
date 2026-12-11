// Shared nav bar item utilities limited to the explicit operations below; no remote or
// persistence workflow is implied.
//
import 'package:material_ui/material_ui.dart' hide AnimatedIcon;
import 'package:zamaan/shared/presentation/home/widgets/animated_nav_bar_icon.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';

/// Shared nav bar item utilities limited to the explicit operations below; no remote or
/// persistence workflow is implied.
class NavBarItem extends StatelessWidget {
  /// Creates NavBarItem from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  const NavBarItem({
    super.key,
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  /// Retained destination component of this nav bar item value.
  final TabDetails destination;

  /// Retained is selected component of this nav bar item value.
  final bool isSelected;

  /// Retained on tap component of this nav bar item value.
  final VoidCallback onTap;

  /// Renders a bounded destination with a full tooltip and accessible label.
  /// Ellipsis changes only the visual label, never its navigation identity.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedColor = colorScheme.primary;
    final unselectedColor = colorScheme.onSurfaceVariant;

    return Semantics(
      selected: isSelected,
      button: true,
      child: Tooltip(
        message: destination.label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: selectedColor.withValues(alpha: 0.1),
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOutCubic,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: isSelected
                  ? selectedColor.withValues(alpha: 0.12)
                  : Colors.transparent,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOutCubic,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: selectedColor.withValues(alpha: 0.3),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),
                  child: AnimatedNavBarIcon(
                    icon: destination.icon,
                    color: isSelected ? selectedColor : unselectedColor,
                    size: 26,
                    duration: const Duration(milliseconds: 250),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: TextStyle(
                    color: isSelected ? selectedColor : unselectedColor,
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    letterSpacing: isSelected ? 0.5 : 0.0,
                  ),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (isSelected)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOutCubic,
                    margin: const EdgeInsets.only(top: 4),
                    height: 3,
                    width: 18,
                    decoration: BoxDecoration(
                      color: selectedColor,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: selectedColor.withValues(alpha: 0.5),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
