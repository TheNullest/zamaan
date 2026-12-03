// Presentation-oriented num conversions. Not a recurrence, timezone-projection or
// persistence policy.
//
import 'package:material_ui/material_ui.dart';

/// Presentation-oriented num conversions. Not a recurrence, timezone-projection or
/// persistence policy.
extension DoubleToSpaceExtension on num? {
  /// Returns this number when non-null, otherwise the supplied fallback. Does not clamp or
  /// validate its numeric range.
  num validate({num value = 0}) => this ?? value;

  /// Square spacer with this non-null logical-pixel width/height. A null receiver throws
  /// through the null assertion.
  Widget get rectSizedBox =>
      SizedBox(height: this!.toDouble(), width: this!.toDouble());

  /// Vertical spacer with this non-null logical-pixel height; a null receiver throws.
  Widget get sizedBoxHeight => SizedBox(height: this!.toDouble());

  /// Horizontal spacer with this non-null logical-pixel width; a null receiver throws.
  Widget get sizedBoxWidth => SizedBox(width: this!.toDouble());

  /// Wraps the vertical spacer for use in a sliver scroll view.
  Widget get sliverSizedBoxHeight => SliverToBoxAdapter(child: sizedBoxHeight);

  /// Wraps the horizontal spacer for use in a sliver scroll view.
  Widget get sliverSizedBoxWidth => SliverToBoxAdapter(child: sizedBoxWidth);

  /// Multiplies the non-null number by 255 and truncates to int; does not clamp values to a
  /// valid alpha range.
  int get asColorAlpha => (this! * 255).toInt();
}
