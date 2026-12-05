import 'package:material_ui/material_ui.dart';

const primaryDark = Color(0xff70c9ba);
const primaryContainerDark = Color(0xff203b3a);
const onPrimaryDark = Color(0xff102522);
const inkDark = Color(0xffedf5f4);
const mutedDark = Color(0xffabbdbd);
const backgroundDark = Color(0xff0b1012);
const mapBackgroundDark = Color(0xff102326);
const surfaceDark = Color(0xff141e20);
const surfaceVariantDark = Color(0xff1e2e31);
const lineDark = Color(0xff2f4447);
const successDark = Color(0xff8bd2ad);
const warningDark = Color(0xfff1bd77);
const dangerDark = Color(0xffff9290);
const offlineDark = Color(0xffabbdbd);

class SalvusColors {
  const SalvusColors({required this.isLight});
  final bool isLight;

  Color get primary => isLight ? const Color(0xff14796e) : primaryDark;
  Color get primaryContainer =>
      isLight ? const Color(0xffd9efea) : primaryContainerDark;
  Color get onPrimary => isLight ? const Color(0xffffffff) : onPrimaryDark;
  Color get ink => isLight ? const Color(0xff132b2e) : inkDark;
  Color get muted => isLight ? const Color(0xff475e60) : mutedDark;
  Color get background => isLight ? const Color(0xfff3f7f6) : backgroundDark;
  Color get mapBackground =>
      isLight ? const Color(0xffe6efed) : mapBackgroundDark;
  Color get surface => isLight ? const Color(0xffffffff) : surfaceDark;
  Color get surfaceVariant =>
      isLight ? const Color(0xffe3eeeb) : surfaceVariantDark;
  Color get line => isLight ? const Color(0xffbdcfcb) : lineDark;
  Color get success => isLight ? const Color(0xff1e6947) : successDark;
  Color get warning => isLight ? const Color(0xff82500a) : warningDark;
  Color get danger => isLight ? const Color(0xffa12b35) : dangerDark;
  Color get offline => isLight ? const Color(0xff526369) : offlineDark;
}

extension SalvusThemeContext on BuildContext {
  SalvusColors get colors =>
      SalvusColors(isLight: Theme.of(this).brightness == Brightness.light);
}

abstract final class SafeSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
}

abstract final class SafeRadius {
  static const small = 12.0;
  static const control = 14.0;
  static const card = 16.0;
  static const map = 22.0;
  static const sheet = 24.0;
  static const pill = 100.0;
}

abstract final class SafeLayout {
  static const contentWidth = 560.0;
  static const desktopBreakpoint = 960.0;
  static const sidebarWidth = 248.0;
  static const pageInset = SafeSpace.lg;
  static const touchTarget = 48.0;
}

abstract final class SafeIcons {
  static const brand = Icons.shield_outlined;
  static const demo = Icons.science_outlined;
  static const language = Icons.language;
  static const person = Icons.person_outline;
  static const tracker = Icons.watch_outlined;
  static const battery = Icons.battery_5_bar;
  static const batteryAlert = Icons.battery_alert_outlined;
  static const network = Icons.cell_tower;
  static const time = Icons.schedule;
  static const accuracy = Icons.gps_fixed;
  static const center = Icons.my_location;
  static const sos = Icons.sos;
  static const addTracker = Icons.add_link;
  static const removeTracker = Icons.link_off;
  static const expand = Icons.expand_more;
  static const success = Icons.check_circle_outline;
}

ThemeData familyTheme([Brightness brightness = Brightness.light]) {
  final colors = SalvusColors(isLight: brightness == Brightness.light);
  const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SafeRadius.control)),
  );
  const minimum = Size.square(SafeLayout.touchTarget);
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          primaryContainer: colors.primaryContainer,
          onPrimaryContainer: colors.ink,
          onError: colors.background,
          surface: colors.surface,
          onSurface: colors.ink,
          onSurfaceVariant: colors.muted,
          surfaceContainerHighest: colors.surfaceVariant,
          outlineVariant: colors.line,
          error: colors.danger,
        ),
    scaffoldBackgroundColor: colors.background,
    dividerColor: colors.line,
    dividerTheme: DividerThemeData(color: colors.line, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 56,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      backgroundColor: colors.surface,
      indicatorColor: colors.primaryContainer,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(SafeRadius.card)),
        side: BorderSide(color: colors.line),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(SafeRadius.sheet)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SafeRadius.sheet),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: minimum, shape: controlShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minimum,
        shape: controlShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: minimum, shape: controlShape),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: minimum),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 600),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(SafeRadius.control)),
      ),
    ),
  );
  final type = base.textTheme;
  return base.copyWith(
    textTheme: type.copyWith(
      displaySmall: type.displaySmall?.copyWith(
        fontSize: 38,
        height: 1.08,
        letterSpacing: -1.25,
        fontWeight: FontWeight.w700,
        color: colors.ink,
      ),
      headlineMedium: type.headlineMedium?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      headlineSmall: type.headlineSmall?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      titleLarge: type.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
      bodyLarge: type.bodyLarge?.copyWith(
        fontSize: 16,
        height: 1.4,
        color: colors.ink,
      ),
      bodyMedium: type.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.4,
        color: colors.muted,
      ),
      bodySmall: type.bodySmall?.copyWith(color: colors.muted),
      titleMedium: type.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -.15,
      ),
      labelMedium: type.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
