import 'package:material_ui/material_ui.dart';

/// Shared matte dark palette and adaptive layout tokens. Light mode retains the
/// existing Material seed; consumers use semantic [ColorScheme] roles.
abstract final class ZamaanDesign {
  /// Editor spacing between related fields.
  static const space = 16.0;

  /// Editor spacing between distinct sections.
  static const gutter = 24.0;

  /// Restrained radius for input and panel outlines.
  static const radius = 12.0;

  /// Narrowest usable width for two editor columns, before text scaling.
  static const splitWidth = 820.0;

  /// Maximum editor content width to limit line length on desktop.
  static const editorWidth = 1080.0;

  /// Builds the light theme with the same outlined fields as dark mode.
  static ThemeData get light => ThemeData.from(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
  ).copyWith(inputDecorationTheme: _fields());

  /// Provides a common field shape and keeps Material's semantic error border.
  static InputDecorationTheme _fields({Color? fill, Color? focus}) =>
      InputDecorationTheme(
        filled: fill != null,
        fillColor: fill,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius)),
        focusedBorder: focus == null
            ? null
            : OutlineInputBorder(
                borderRadius: BorderRadius.circular(radius),
                borderSide: BorderSide(color: focus, width: 2),
              ),
      );

  /// Maps the approved palette to Material roles for dark surfaces and controls.
  static ThemeData get dark {
    const background = Color(0xff000000);
    const surface = Color(0xff101014);
    const elevated = Color(0xff19191f);
    const border = Color(0xff292930);
    const primary = Color(0xff7c3aed);
    const secondary = Color(0xffa78bfa);
    const text = Color(0xfff8fafc);
    const muted = Color(0xffa1a1aa);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ).copyWith(
          surface: surface,
          surfaceContainerLowest: background,
          surfaceContainerLow: surface,
          surfaceContainer: surface,
          surfaceContainerHigh: elevated,
          surfaceContainerHighest: elevated,
          surfaceBright: elevated,
          onSurface: text,
          onSurfaceVariant: muted,
          outline: muted,
          outlineVariant: border,
          primary: primary,
          onPrimary: text,
          secondary: secondary,
          secondaryContainer: elevated,
          onSecondaryContainer: text,
          primaryContainer: elevated,
          onPrimaryContainer: text,
          surfaceTint: Colors.transparent,
        );
    return ThemeData.from(colorScheme: scheme).copyWith(
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      // Purple on black uses the lighter accent for text actions; the saturated
      // primary remains the filled-button background with a light foreground.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: secondary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: secondary),
      ),
      inputDecorationTheme: _fields(fill: elevated, focus: secondary),
    );
  }
}

/// A flat bordered section with an optional heading and a consistent inset.
class EditorSection extends StatelessWidget {
  /// Wraps [child] in a themed surface and labels it with [title] when supplied.
  const EditorSection({super.key, this.title, required this.child});

  /// Meaningful section heading, omitted where surrounding labels suffice.
  final String? title;

  /// Section content; the host owns scrolling and any responsive columns.
  final Widget child;

  /// Uses inherited directionality, type scale and semantic surface colors.
  /// Material owns the panel fill so descendant actions can paint ink over it.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ZamaanDesign.space),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final heading?) ...[
              Semantics(
                header: true,
                child: Text(heading, style: theme.textTheme.titleMedium),
              ),
              const SizedBox(height: ZamaanDesign.space),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
