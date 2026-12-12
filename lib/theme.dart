import 'package:material_ui/material_ui.dart';

// Modernes Lila mit Salbeigrün – alle Farben und Komponenten-Stile nur hier.
const ink = Color(0xFF2E2538); // Pflaume, fast schwarz
const primary = Color(0xFF6B4E8C); // Lila, 6.3:1 auf background
const primaryDeep = Color(0xFF4E3868);
const sage = Color(0xFF57745F); // Salbei, 4.8:1 auf background
const sageDeep = Color(0xFF4F6E59); // Ende des Kopf-Verlaufs, weißer Text 5.6:1
const sageSoft = Color(0xFFE2ECE4);
const lavenderSoft = Color(0xFFECE4F4);
const muted = Color(0xFF6A6274); // 5.4:1 auf background
const line = Color(0xFFE8E2EA);
const surface = Color(0xFFFFFFFF);
const background = Color(0xFFF6F3F8); // leicht lila getöntes Weiß
const navBackground = surface;
const selectedTint = lavenderSoft;
const tagBackground = sageSoft;
const errorBackground = Color(0xFFFAEAE7);
const onHeader = Color(0xFFFFFFFF);
const onHeaderMuted = Color(0xE6FFFFFF); // 90 % Weiß, auch auf dem Salbei-Ende lesbar

/// Kopfbereich der Tabs: Lila fließt in Salbei.
const headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [primaryDeep, primary, sageDeep],
  stops: [0, 0.55, 1],
);

const softShadow = [BoxShadow(color: Color(0x1A4E3868), blurRadius: 24, offset: Offset(0, 8))];

const headerTitleStyle = TextStyle(color: onHeader, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1);
const headerSubtitleStyle = TextStyle(color: onHeaderMuted, fontSize: 14, height: 1.3);
const h1Style = TextStyle(color: ink, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8);
const cardTitleStyle = TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w700);
const verseStyle = TextStyle(color: ink, fontSize: 17, height: 1.55, fontFamily: 'serif');
const quoteStyle = TextStyle(color: ink, fontSize: 17, height: 1.5, fontFamily: 'serif', fontStyle: FontStyle.italic);
const metaStyle = TextStyle(color: muted, fontSize: 13, height: 1.35);
const syllableCountStyle = TextStyle(color: sage, fontSize: 13, fontWeight: FontWeight.w700);
const labelStyle = TextStyle(color: sage, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8);

const cardRadius = BorderRadius.all(Radius.circular(24));
const cardDecoration = BoxDecoration(color: surface, borderRadius: cardRadius, boxShadow: softShadow);

InputDecoration inputDecoration(String hint, {Widget? suffix}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: muted),
  suffixIcon: suffix,
  filled: true,
  fillColor: surface,
  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: const BorderSide(color: line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: const BorderSide(color: primary, width: 1.6),
  ),
);

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: primary,
    primary: primary,
    onPrimary: onHeader,
    secondary: sage,
    primaryContainer: lavenderSoft,
    onPrimaryContainer: primaryDeep,
    surface: background,
  ),
  scaffoldBackgroundColor: background,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    foregroundColor: ink,
    elevation: 0,
  ),
  chipTheme: ChipThemeData(
    shape: const StadiumBorder(),
    side: BorderSide.none,
    backgroundColor: surface,
    selectedColor: primary,
    checkmarkColor: onHeader,
    // Ausgewählte Chips: Lila mit weißer Schrift (secondaryLabelStyle), sonst Tinte.
    labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w600),
    secondaryLabelStyle: const TextStyle(color: onHeader, fontWeight: FontWeight.w600),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : surface),
      foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onHeader : ink),
      iconColor: const WidgetStatePropertyAll(onHeader),
      side: const WidgetStatePropertyAll(BorderSide(color: line)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 14)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: onHeader,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: primary,
    foregroundColor: onHeader,
    elevation: 6,
    shape: StadiumBorder(),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: navBackground,
    surfaceTintColor: Colors.transparent,
    indicatorColor: primary,
    height: 72,
    iconTheme: WidgetStateProperty.resolveWith(
      (s) => IconThemeData(color: s.contains(WidgetState.selected) ? onHeader : muted),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (s) => TextStyle(
        fontSize: 12,
        color: s.contains(WidgetState.selected) ? primary : muted,
        fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: background,
    surfaceTintColor: Colors.transparent,
    showDragHandle: true,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: cardRadius),
  ),
  popupMenuTheme: const PopupMenuThemeData(
    color: surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
  ),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
  ),
);
