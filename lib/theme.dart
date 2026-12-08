// import 'package:flutter/material.dart';

// /// Colours taken from the web app: dark navy sidebar, blue accent, soft grey page background.
// class AppColors {
//   static const navy = Color(0xFF0F1B3D);
//   static const blue = Color(0xFF2563EB);
//   static const page = Color(0xFFF4F6FB);
//   static const ink = Color(0xFF111A2E);

//   /// The thin outline of cards and fields.
//   static const line = Color(0xFFE2E7F2);
// }

// ThemeData buildTheme() {
//   final scheme = ColorScheme.fromSeed(
//     seedColor: AppColors.blue,
//     primary: AppColors.blue,
//   );
//   final radius = BorderRadius.circular(14);
//   return ThemeData(
//     useMaterial3: true,
//     colorScheme: scheme,
//     scaffoldBackgroundColor: AppColors.page,
//     // A little roomier text lines: Hindi letters carry marks above and below the line.
//     textTheme: Typography.material2021().black.apply(
//       bodyColor: AppColors.ink,
//       displayColor: AppColors.ink,
//       heightFactor: 1.08,
//     ),
//     appBarTheme: const AppBarTheme(
//       backgroundColor: AppColors.navy,
//       foregroundColor: Colors.white,
//       elevation: 0,
//       centerTitle: false,
//       titleTextStyle: TextStyle(
//         color: Colors.white,
//         fontSize: 20,
//         fontWeight: FontWeight.w700,
//       ),
//     ),
//     // Soft white cards with a hairline border instead of heavy shadows.
//     cardTheme: CardThemeData(
//       color: Colors.white,
//       elevation: 0,
//       margin: EdgeInsets.zero,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: const BorderSide(color: AppColors.line),
//       ),
//     ),
//     inputDecorationTheme: InputDecorationTheme(
//       filled: true,
//       fillColor: Colors.white,
//       border: OutlineInputBorder(borderRadius: radius),
//       enabledBorder: OutlineInputBorder(
//         borderRadius: radius,
//         borderSide: const BorderSide(color: AppColors.line),
//       ),
//     ),
//     filledButtonTheme: FilledButtonThemeData(
//       style: FilledButton.styleFrom(
//         minimumSize: const Size.fromHeight(52),
//         textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
//         shape: RoundedRectangleBorder(borderRadius: radius),
//       ),
//     ),
//     chipTheme: ChipThemeData(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//       side: const BorderSide(color: AppColors.line),
//     ),
//     // Bottom bar: always show the word under each icon, with a pill behind the chosen tab.
//     navigationBarTheme: NavigationBarThemeData(
//       backgroundColor: Colors.white,
//       surfaceTintColor: Colors.transparent,
//       elevation: 8,
//       height: 70,
//       indicatorColor: const Color(0xFFDCE7FF),
//       labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
//       labelTextStyle: WidgetStateProperty.resolveWith(
//         (states) => TextStyle(
//           fontSize: 12,
//           fontWeight: states.contains(WidgetState.selected)
//               ? FontWeight.w700
//               : FontWeight.w500,
//         ),
//       ),
//     ),
//   );
// }
import 'package:flutter/material.dart';

/// Colours taken from the web app: dark navy sidebar, blue accent, soft grey page background.
class AppColors {
  static const navy = Color(0xFF0F1B3D);
  static const blue = Color(0xFF2563EB);
  static const page = Color(0xFFF4F6FB);
  static const ink = Color(0xFF111A2E);

  /// The thin outline of cards and fields.
  static const line = Color(0xFFE2E7F2);

  /// Secondary grey text (hints, captions, labels).
  static const muted = Color(0xFF64748B);

  /// A very light fill for tab bars and soft panels.
  static const soft = Color(0xFFF1F5F9);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.blue,
    primary: AppColors.blue,
  );
  final radius = BorderRadius.circular(14);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.page,
    // A little roomier text lines: Hindi letters carry marks above and below the line.
    textTheme: Typography.material2021().black.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
      heightFactor: 1.08,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    // Soft white cards with a hairline border instead of heavy shadows.
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: const BorderSide(color: AppColors.line),
    ),
    // Bottom bar: always show the word under each icon, with a pill behind the chosen tab.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      height: 70,
      indicatorColor: const Color(0xFFDCE7FF),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
  );
}