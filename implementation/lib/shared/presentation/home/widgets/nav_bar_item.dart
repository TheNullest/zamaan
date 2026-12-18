import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';

/// Visual disclosure of a destination, independent of branch identity.
enum NavItemLayout {
  /// Stacked icon and label in a bounded bottom-bar slot.
  compact,

  /// Icon with a complete tooltip and accessible name on intermediate widths.
  iconOnly,

  /// Leading icon and label in a full-width sidebar row.
  horizontal,
}

/// Flat, keyboard-focusable navigation control used by each shell layout.
class NavBarItem extends StatelessWidget {
  /// Uses [destination] for presentation and [onTap] for router-owned selection.
  const NavBarItem({
    super.key,
    required this.destination,
    required this.isSelected,
    required this.onTap,
    this.layout = NavItemLayout.compact,
    this.tooltip,
  });

  /// Localized icon and complete destination name.
  final TabDetails destination;

  /// Whether this destination represents the current branch.
  final bool isSelected;

  /// Existing navigation command; does not mutate business data.
  final VoidCallback onTap;

  /// Presentation chosen by the containing shell, not the user display mode.
  final NavItemLayout layout;

  /// Optional distinct tooltip for a shortcut that is not a branch.
  final String? tooltip;

  /// Insets on either side of a compact navigation label.
  static const _compactHorizontalPadding = 4.0;

  /// Measures a full compact [label] at its selected weight and current scale.
  /// Reserving the bolder width keeps slots stable when selection moves.
  static double preferredCompactWidth(BuildContext context, String label) {
    final style = DefaultTextStyle.of(context).style.merge(
      Theme.of(context).textTheme.labelSmall
          ?.copyWith(fontWeight: FontWeight.w700),
    );
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble() + 2 * _compactHorizontalPadding;
    painter.dispose();
    return width;
  }

  /// Uses semantic theme colors and a flat selected surface. Visual truncation
  /// never removes the complete tooltip, accessible name or hit surface.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.brightness == Brightness.dark
        ? scheme.secondary
        : scheme.primary;
    final color = isSelected ? accent : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(12);
    final horizontal = layout == NavItemLayout.horizontal;
    final icon = Icon(destination.icon, size: 24, color: color);
    final label = Text(
      destination.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: horizontal ? TextAlign.start : TextAlign.center,
      style:
          (horizontal ? theme.textTheme.labelLarge : theme.textTheme.labelSmall)
              ?.copyWith(
                color: color,
                height: 1.2,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
    );

    return Semantics(
      label: destination.label,
      selected: isSelected,
      button: true,
      child: Tooltip(
        message: tooltip ?? destination.label,
        excludeFromSemantics: true,
        child: Material(
          color: isSelected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            focusColor: accent.withValues(alpha: 0.16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontal ? 12 : _compactHorizontalPadding,
                  vertical: 6,
                ),
                child: ExcludeSemantics(
                  child: switch (layout) {
                    NavItemLayout.horizontal => Row(
                      children: [
                        icon,
                        const SizedBox(width: 12),
                        Expanded(child: label),
                        if (isSelected) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.circle, size: 8, color: accent),
                        ],
                      ],
                    ),
                    NavItemLayout.iconOnly => Center(child: icon),
                    NavItemLayout.compact => Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        icon,
                        const SizedBox(height: 4),
                        label,
                        const SizedBox(height: 4),
                        Container(
                          height: 3,
                          width: 18,
                          decoration: BoxDecoration(
                            color: isSelected ? accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
