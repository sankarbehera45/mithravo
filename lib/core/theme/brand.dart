import 'package:material_ui/material_ui.dart';

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const edge = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const target = 48.0;
  static const column = 600.0;
  static const radius = 12.0;
}

abstract final class Brand {
  static const deep = Color(0xff103c3c);
  static const teal = Color(0xff00665b);
  static const paper = Color(0xfffffcf6);
  static const ink = Color(0xff152f30);
  static const muted = Color(0xff486261);
  static const rule = Color(0xffd5e0db);
  static const wash = Color(0xffe2f2ea);
  static const brick = Color(0xffa13f25);
  static const gold = Color(0xffffbb70);
  static const success = Color(0xff176747);
  static const warning = Color(0xff885000);
  static const error = Color(0xffac3038);

  static ThemeData get light {
    final colors = ColorScheme.fromSeed(seedColor: teal).copyWith(
      primary: teal,
      onPrimary: Colors.white,
      secondary: brick,
      surface: paper,
      onSurface: ink,
      onSurfaceVariant: muted,
      primaryContainer: wash,
      onPrimaryContainer: deep,
      secondaryContainer: wash,
      onSecondaryContainer: deep,
      outline: muted,
      outlineVariant: rule,
      error: error,
      surfaceTint: Colors.transparent,
    );
    const radius = BorderRadius.all(Radius.circular(Space.radius));
    const shape = RoundedRectangleBorder(borderRadius: radius);
    final base = ThemeData(colorScheme: colors);
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
    return base.copyWith(
      scaffoldBackgroundColor: paper,
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge!.copyWith(
          fontSize: 32,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
        ),
        titleLarge: text.titleLarge!.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
        ),
        titleMedium: text.titleMedium!.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -.25,
        ),
        bodyLarge: text.bodyLarge!.copyWith(fontSize: 16, letterSpacing: 0),
        bodyMedium: text.bodyMedium!.copyWith(
          fontSize: 14,
          color: muted,
          letterSpacing: 0,
          height: 1.45,
        ),
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: paper,
        foregroundColor: ink,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: rule, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          shape: shape,
          textStyle: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size.square(Space.target),
          shape: shape,
        ),
      ),
      inputDecorationTheme: const InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: radius),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: muted),
        ),
        contentPadding: EdgeInsets.all(Space.lg),
      ),
      chipTheme: ChipThemeData(
        selectedColor: teal,
        backgroundColor: Colors.white,
        // A tick would change the width and make the other chips jump.
        showCheckmark: false,
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected) ? teal : rule,
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.md,
        ),
        labelStyle: text.labelLarge!.copyWith(
          fontSize: 15,
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? Colors.white : ink,
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: paper,
        indicatorColor: wash,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: paper,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Space.xl)),
        ),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: paper, shape: shape),
    );
  }
}
