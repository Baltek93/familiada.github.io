import 'package:flutter/material.dart';

/// Dostępne motywy gry. Pierwszy jest domyślny.
enum AppThemeId {
  cosmic('Kosmiczny'),
  classic('Klasyczny');

  const AppThemeId(this.label);
  final String label;
}

/// Czcionki wbudowane w aplikację (assets/fonts) — działają offline.
abstract final class AppFonts {
  /// Nagłówki, plansza — kosmiczny krój.
  static const display = 'Audiowide';

  /// Tekst — techniczny, czytelny krój.
  static const body = 'Rajdhani';
}

ThemeData buildAppTheme(AppThemeId id) => switch (id) {
      AppThemeId.cosmic => _cosmicTheme(),
      AppThemeId.classic => _classicTheme(),
    };

/// Obecny wygląd gry — bez zmian.
ThemeData _classicTheme() => ThemeData(
      primarySwatch: Colors.blue,
      extensions: [FamiliadaPalette.classic, FamiliadaIcons.classic],
    );

ThemeData _cosmicTheme() {
  const p = FamiliadaPalette.cosmic;
  final scheme = ColorScheme.fromSeed(
    seedColor: CosmicColors.violet,
    brightness: Brightness.dark,
  ).copyWith(
    primary: CosmicColors.violetLight,
    onPrimary: Colors.white,
    secondary: CosmicColors.cyan,
    onSecondary: CosmicColors.space,
    tertiary: CosmicColors.magenta,
    error: CosmicColors.red,
    surface: CosmicColors.surface,
    onSurface: CosmicColors.text,
    onSurfaceVariant: CosmicColors.muted,
    surfaceContainerHighest: CosmicColors.surfaceHigh,
    outline: CosmicColors.outline,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFonts.body,
    scaffoldBackgroundColor: CosmicColors.space,
  );

  TextStyle? display(TextStyle? s) =>
      s?.copyWith(fontFamily: AppFonts.display, letterSpacing: 1.2);

  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      displayLarge: display(text.displayLarge),
      displayMedium: display(text.displayMedium),
      displaySmall: display(text.displaySmall),
      headlineLarge: display(text.headlineLarge),
      headlineMedium: display(text.headlineMedium),
      headlineSmall: display(text.headlineSmall),
      titleLarge: display(text.titleLarge),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.hostAppBar,
      foregroundColor: p.hostAppBarForeground,
      centerTitle: true,
      titleTextStyle: const TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 20,
        letterSpacing: 1.5,
        color: CosmicColors.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: CosmicColors.surface.withValues(alpha: 0.92),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CosmicColors.outline),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: CosmicColors.surfaceHigh,
    ),
    extensions: const [FamiliadaPalette.cosmic, FamiliadaIcons.cosmic],
  );
}

/// Paleta motywu kosmicznego.
abstract final class CosmicColors {
  static const space = Color(0xFF070818); // tło — głęboki kosmos
  static const surface = Color(0xFF12142B); // karty
  static const surfaceHigh = Color(0xFF1E2148);
  static const outline = Color(0xFF2E3270);
  static const violet = Color(0xFF7C4DFF);
  static const violetLight = Color(0xFF9D7BFF);
  static const cyan = Color(0xFF22D3EE); // neon
  static const magenta = Color(0xFFFF4FD8);
  static const teal = Color(0xFF2DD4BF); // odkryte
  static const amber = Color(0xFFFFB547); // ukryte
  static const gold = Color(0xFFFACC15); // punkty
  static const red = Color(0xFFFF4D6D); // błędy
  static const text = Color(0xFFE6E8FF);
  static const muted = Color(0xFF8A8FB8);
}

/// Kolory gry jako tokeny — ekrany nie używają kolorów wpisanych na sztywno.
@immutable
class FamiliadaPalette extends ThemeExtension<FamiliadaPalette> {
  const FamiliadaPalette({
    required this.hostBackground,
    required this.hostAppBar,
    required this.hostAppBarForeground,
    required this.accent,
    required this.revealed,
    required this.revealedSurface,
    required this.hidden,
    required this.hiddenSurface,
    required this.pending,
    required this.pendingText,
    required this.points,
    required this.highlight,
    required this.danger,
    required this.success,
    required this.mutedText,
    required this.codeBackground,
    required this.adminAppBar,
    required this.tag,
    required this.homeCard,
    required this.menuPlay,
    required this.menuBoard,
    required this.menuHost,
    required this.menuAdd,
    required this.menuList,
    required this.menuScoreboard,
    required this.menuForeground,
    required this.boardBackground,
    required this.boardText,
    required this.boardTitleText,
    required this.boardPoints,
    required this.boardGlow,
    required this.errorX,
    required this.errorBoxBorder,
    required this.starfield,
    required this.homeBackgroundImage,
  });

  final Color hostBackground;
  final Color hostAppBar;
  final Color hostAppBarForeground;

  /// Nagłówki sekcji, akcenty.
  final Color accent;

  /// Odkryta odpowiedź / pokazane pytanie.
  final Color revealed;
  final Color revealedSurface;

  /// Ukryte pytanie.
  final Color hidden;
  final Color hiddenSurface;

  /// Nieodkryta odpowiedź (kółko, etykieta punktów).
  final Color pending;
  final Color pendingText;

  /// Liczba punktów drużyny.
  final Color points;

  /// Wyróżnienie: zwycięzca, trofeum.
  final Color highlight;
  final Color danger;
  final Color success;
  final Color mutedText;
  final Color codeBackground;
  final Color adminAppBar;

  /// Etykiety (np. kategoria pytania).
  final Color tag;
  final Color homeCard;

  /// Przyciski menu (null = domyślny styl motywu).
  final Color? menuPlay;
  final Color? menuBoard;
  final Color? menuHost;
  final Color? menuAdd;
  final Color? menuList;
  final Color? menuScoreboard;
  final Color? menuForeground;

  /// Plansza (null = domyślne kolory motywu).
  final Color? boardBackground;
  final Color? boardText;
  final Color? boardTitleText;
  final Color? boardPoints;

  /// Neonowa poświata napisów na planszy (null = brak).
  final Color? boardGlow;
  final Color errorX;
  final Color errorBoxBorder;

  /// Rysowane gwiezdne tło zamiast jednolitego koloru.
  final bool starfield;

  /// Tło menu; null = gwiezdne tło.
  final String? homeBackgroundImage;

  static final classic = FamiliadaPalette(
    hostBackground: Colors.grey[100]!,
    hostAppBar: Colors.deepPurple,
    hostAppBarForeground: Colors.white,
    accent: Colors.deepPurple,
    revealed: Colors.green,
    revealedSurface: Colors.green[50]!,
    hidden: Colors.orange,
    hiddenSurface: Colors.orange[50]!,
    pending: Colors.grey[300]!,
    pendingText: Colors.grey[600]!,
    points: Colors.green[700]!,
    highlight: Colors.amber,
    danger: Colors.red,
    success: Colors.green,
    mutedText: Colors.grey[600]!,
    codeBackground: Colors.grey[200]!,
    adminAppBar: Colors.blue,
    tag: Colors.blue[700]!,
    homeCard: Colors.white.withValues(alpha: 0.9),
    menuPlay: Colors.purple,
    menuBoard: null,
    menuHost: Colors.deepPurple,
    menuAdd: Colors.green,
    menuList: Colors.orange,
    menuScoreboard: Colors.teal,
    menuForeground: Colors.white,
    boardBackground: null,
    boardText: null,
    boardTitleText: null,
    boardPoints: null,
    boardGlow: null,
    errorX: Colors.red,
    errorBoxBorder: Colors.grey[400]!,
    starfield: false,
    homeBackgroundImage: 'assets/images/background.jpg',
  );

  static const cosmic = FamiliadaPalette(
    hostBackground: CosmicColors.space,
    hostAppBar: CosmicColors.surface,
    hostAppBarForeground: CosmicColors.text,
    accent: CosmicColors.cyan,
    revealed: CosmicColors.teal,
    revealedSurface: Color(0x332DD4BF),
    hidden: CosmicColors.amber,
    hiddenSurface: Color(0x29FFB547),
    pending: CosmicColors.surfaceHigh,
    pendingText: CosmicColors.muted,
    points: CosmicColors.gold,
    highlight: CosmicColors.gold,
    danger: CosmicColors.red,
    success: Color(0xFF14B8A6),
    mutedText: CosmicColors.muted,
    codeBackground: CosmicColors.surfaceHigh,
    adminAppBar: CosmicColors.surface,
    tag: CosmicColors.cyan,
    homeCard: Color(0xD912142B),
    menuPlay: CosmicColors.violet,
    menuBoard: Color(0xFF1E2250),
    menuHost: Color(0xFF3B2C8F),
    menuAdd: Color(0xFF0E7490),
    menuList: Color(0xFF9D174D),
    menuScoreboard: Color(0xFF92400E),
    menuForeground: Colors.white,
    boardBackground: Color(0xFF04050F),
    boardText: Color(0xFF7DF9FF),
    boardTitleText: CosmicColors.text,
    boardPoints: CosmicColors.gold,
    boardGlow: CosmicColors.cyan,
    errorX: CosmicColors.red,
    errorBoxBorder: CosmicColors.outline,
    starfield: true,
    homeBackgroundImage: null,
  );

  @override
  FamiliadaPalette copyWith() => this;

  // Motywy przełączają się natychmiast — bez płynnego przejścia kolorów.
  @override
  FamiliadaPalette lerp(FamiliadaPalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Ikony gry zależne od motywu. Ikony menu są null w motywie klasycznym
/// (tam przyciski menu nie miały ikon).
@immutable
class FamiliadaIcons extends ThemeExtension<FamiliadaIcons> {
  const FamiliadaIcons({
    required this.question,
    required this.next,
    required this.reset,
    required this.error,
    required this.trophy,
    required this.info,
    required this.add,
    required this.success,
    required this.addToTeam,
    required this.theme,
    this.menuPlay,
    this.menuBoard,
    this.menuHost,
    this.menuAdd,
    this.menuList,
    this.menuScoreboard,
  });

  final IconData question;
  final IconData next;
  final IconData reset;
  final IconData error;
  final IconData trophy;
  final IconData info;
  final IconData add;
  final IconData success;
  final IconData addToTeam;
  final IconData theme;
  final IconData? menuPlay;
  final IconData? menuBoard;
  final IconData? menuHost;
  final IconData? menuAdd;
  final IconData? menuList;
  final IconData? menuScoreboard;

  static const classic = FamiliadaIcons(
    question: Icons.help_outline,
    next: Icons.skip_next,
    reset: Icons.refresh,
    error: Icons.close,
    trophy: Icons.emoji_events,
    info: Icons.info_outline,
    add: Icons.add_circle,
    success: Icons.check_circle,
    addToTeam: Icons.arrow_forward,
    theme: Icons.palette_outlined,
  );

  static const cosmic = FamiliadaIcons(
    question: Icons.satellite_alt,
    next: Icons.rocket_launch,
    reset: Icons.cyclone,
    error: Icons.close,
    trophy: Icons.auto_awesome,
    info: Icons.travel_explore,
    add: Icons.flare,
    success: Icons.verified,
    addToTeam: Icons.north_east,
    theme: Icons.palette_outlined,
    menuPlay: Icons.rocket_launch,
    menuBoard: Icons.public,
    menuHost: Icons.satellite_alt,
    menuAdd: Icons.flare,
    menuList: Icons.explore,
    menuScoreboard: Icons.leaderboard,
  );

  @override
  FamiliadaIcons copyWith() => this;

  @override
  FamiliadaIcons lerp(FamiliadaIcons? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Wygodny dostęp: `context.palette`, `context.icons`.
extension FamiliadaThemeContext on BuildContext {
  FamiliadaPalette get palette =>
      Theme.of(this).extension<FamiliadaPalette>() ?? FamiliadaPalette.classic;

  FamiliadaIcons get icons =>
      Theme.of(this).extension<FamiliadaIcons>() ?? FamiliadaIcons.classic;
}
