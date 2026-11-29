import 'package:flutter/painting.dart';

/// The validated palettes of docs/design/DIRECTION.md: [KibuoPalette.day],
/// and [KibuoPalette.night], the dark theme's « Nuit » (SYSTEM, 29 November
/// 2026). Each colour reads the palette in use, set with the theme.
///
/// Each tint comes with the ink colour that reads on it, so a widget picks a
/// pair rather than two unrelated colours.
abstract final class KibuoColors {
  /// The palette in use, set with the app's brightness (`KibuoTheming`).
  static KibuoPalette current = KibuoPalette.day;

  /// Whether kibuo is in « Nuit », for the few colours made rather than
  /// read from the palette (a category's tile).
  static bool get isNight => identical(current, KibuoPalette.night);

  // Base.
  static Color get background => current.background;

  static Color get surface => current.surface;

  static Color get ink => current.ink;

  static Color get inkSecondary => current.inkSecondary;

  static Color get inkMuted => current.inkMuted;

  static Color get line => current.line;

  static Color get lineStrong => current.lineStrong;

  static Color get track => current.track;

  static Color get fill => current.fill;

  /// Under the subcategories of an opened category.
  static Color get fillSoft => current.fillSoft;

  // Brand.
  static Color get mint => current.mint;

  static Color get coin => current.coin;

  // Meaning: good, money coming in.
  static Color get accent => current.accent;

  static Color get accentTint => current.accentTint;

  static Color get accentTintStrong => current.accentTintStrong;

  /// A dark green for text on the mint « Dépense » choice.
  static Color get accentDeep => current.accentDeep;

  /// An opened category's toggle.
  /// The words of the strip under the available amount (canvas
  /// Total_positif).
  static Color get accentStripInk => current.accentStripInk;

  static Color get accentTintOpen => current.accentTintOpen;

  /// A draft income's dashes (its card is [accentTint]).
  static Color get accentDash => current.accentDash;

  // Meaning: what I owe, money going out.
  static Color get debtInk => current.debtInk;

  static Color get debtTint => current.debtTint;

  static Color get debtLine => current.debtLine;

  /// The edge of an expense's amount card.
  static Color get debtEdge => current.debtEdge;

  /// A draft expense's card and its dashes (canvas BrouillonA3).
  static Color get debtDraft => current.debtDraft;

  static Color get debtDash => current.debtDash;

  // Meaning: projects, money set aside.
  static Color get projectInk => current.projectInk;

  /// Text on the project tint, in a reminder (canvas SauvW2Premiere).
  static Color get projectDeep => current.projectDeep;

  static Color get projectTint => current.projectTint;

  static Color get projectLine => current.projectLine;

  /// A project's empty bar (canvas Projets).
  static Color get projectTrack => current.projectTrack;

  /// A transfer's amount card and its edge (canvas TransfertMeme).
  static Color get transferTint => current.transferTint;

  static Color get transferEdge => current.transferEdge;

  /// A draft transfer's dashes (its card is [transferTint]).
  static Color get transferDash => current.transferDash;

  // The Aperçu's chart (canvas ApercuP2): entries' bars, the bars of what
  // has not begun yet, and the compared period's curve. Exits' bars are
  // [debtLine], the compared period's sticks [track].
  static Color get chartIn => current.chartIn;

  static Color get chartOutAhead => current.chartOutAhead;

  static Color get chartInAhead => current.chartInAhead;

  static Color get chartCompared => current.chartCompared;

  // Meaning: warning (budget at 80 %).
  static Color get warning => current.warning;

  static Color get warningInk => current.warningInk;

  static Color get warningTint => current.warningTint;

  /// A note asking for attention (canvas OperationCarteBrouillon).
  static Color get warningSoft => current.warningSoft;

  static Color get warningSoftInk => current.warningSoftInk;

  /// The ring around a debt's day, due soon (canvas DettesListeDois).
  static Color get warningTrack => current.warningTrack;

  // Meaning: late or over budget.
  static Color get danger => current.danger;

  /// What fills a danger button held down.
  static Color get dangerTint => current.dangerTint;

  /// A late debt's day: its square, its number and its ring (canvas
  /// DettesListeDois).
  static Color get dangerSoft => current.dangerSoft;

  static Color get dangerDeep => current.dangerDeep;

  static Color get dangerTrack => current.dangerTrack;

  /// Late, written on ink (the chosen tab of Dettes et créances).
  static Color get dangerOnInk => current.dangerOnInk;

  /// A debt's day, not yet due, and once settled (canvas DettesListeDois).
  static Color get accentSoft => current.accentSoft;

  static Color get accentDone => current.accentDone;

  // The veil behind a sheet: ink at 42 %, the page below stays readable.
  static Color get scrim => current.scrim;

  /// The light veil behind a menu or the month picker: ink at 12 %.
  static Color get veil => current.veil;

  /// The blurred background's darkness: ink at 32 %, over a blur of 8
  /// (DIRECTION « Fond flouté », 27 November 2026).
  static Color get blurVeil => current.blurVeil;

  /// The shadow of a bar floating over the content (keypad, selection).
  static Color get barShadow => current.barShadow;

  /// The shadow of the + fan's choices.
  static Color get fanShadow => current.fanShadow;

  // Added with the dark theme (29 November 2026).
  /// Text and icons on mint, whatever the theme: always ink.
  static Color get onMint => current.onMint;

  /// The green of an arrow or a word on mint, whatever the theme.
  static Color get accentOnMint => current.accentOnMint;

  /// The green of an icon or a word on ink (a toast, a tip): mint on the
  /// dark ink of the day, the day's green on the light ink of the night.
  static Color get accentOnInk => current.accentOnInk;

  /// The floating bottom bar (SYSTEM: barre du bas).
  static Color get bar => current.bar;

  /// The bottom bar's edge.
  static Color get barEdge => current.barEdge;

  /// The bottom bar's shadow: ink at 16 %, black at 45 % at night.
  static Color get bottomBarShadow => current.bottomBarShadow;
}

/// One palette: a colour for every role of [KibuoColors].
class KibuoPalette {
  const KibuoPalette({
    required this.background,
    required this.surface,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.line,
    required this.lineStrong,
    required this.track,
    required this.fill,
    required this.fillSoft,
    required this.mint,
    required this.coin,
    required this.accent,
    required this.accentTint,
    required this.accentTintStrong,
    required this.accentDeep,
    required this.accentStripInk,
    required this.accentTintOpen,
    required this.accentDash,
    required this.debtInk,
    required this.debtTint,
    required this.debtLine,
    required this.debtEdge,
    required this.debtDraft,
    required this.debtDash,
    required this.projectInk,
    required this.projectDeep,
    required this.projectTint,
    required this.projectLine,
    required this.projectTrack,
    required this.transferTint,
    required this.transferEdge,
    required this.transferDash,
    required this.chartIn,
    required this.chartOutAhead,
    required this.chartInAhead,
    required this.chartCompared,
    required this.warning,
    required this.warningInk,
    required this.warningTint,
    required this.warningSoft,
    required this.warningSoftInk,
    required this.warningTrack,
    required this.danger,
    required this.dangerTint,
    required this.dangerSoft,
    required this.dangerDeep,
    required this.dangerTrack,
    required this.dangerOnInk,
    required this.accentSoft,
    required this.accentDone,
    required this.scrim,
    required this.veil,
    required this.blurVeil,
    required this.barShadow,
    required this.fanShadow,
    required this.onMint,
    required this.accentOnMint,
    required this.accentOnInk,
    required this.bar,
    required this.barEdge,
    required this.bottomBarShadow,
  });

  final Color background;
  final Color surface;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color line;
  final Color lineStrong;
  final Color track;
  final Color fill;
  final Color fillSoft;
  final Color mint;
  final Color coin;
  final Color accent;
  final Color accentTint;
  final Color accentTintStrong;
  final Color accentDeep;
  final Color accentStripInk;
  final Color accentTintOpen;
  final Color accentDash;
  final Color debtInk;
  final Color debtTint;
  final Color debtLine;
  final Color debtEdge;
  final Color debtDraft;
  final Color debtDash;
  final Color projectInk;
  final Color projectDeep;
  final Color projectTint;
  final Color projectLine;
  final Color projectTrack;
  final Color transferTint;
  final Color transferEdge;
  final Color transferDash;
  final Color chartIn;
  final Color chartOutAhead;
  final Color chartInAhead;
  final Color chartCompared;
  final Color warning;
  final Color warningInk;
  final Color warningTint;
  final Color warningSoft;
  final Color warningSoftInk;
  final Color warningTrack;
  final Color danger;
  final Color dangerTint;
  final Color dangerSoft;
  final Color dangerDeep;
  final Color dangerTrack;
  final Color dangerOnInk;
  final Color accentSoft;
  final Color accentDone;
  final Color scrim;
  final Color veil;
  final Color blurVeil;
  final Color barShadow;
  final Color fanShadow;
  final Color onMint;
  final Color accentOnMint;
  final Color accentOnInk;
  final Color bar;
  final Color barEdge;
  final Color bottomBarShadow;

  /// The light theme, validated screen by screen since November 2026.
  static const day = KibuoPalette(
    background: Color(0xFFEEF1F7),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF0E1320),
    inkSecondary: Color(0xFF525D73),
    inkMuted: Color(0xFF8A93A6),
    line: Color(0xFFC9CFDB),
    lineStrong: Color(0xFFB6BDCB),
    track: Color(0xFFDDE2EC),
    fill: Color(0xFFE4E8F0),
    fillSoft: Color(0xFFF4F6FA),
    mint: Color(0xFF5EEAB5),
    coin: Color(0xFFFFC247),
    accent: Color(0xFF0A7355),
    accentTint: Color(0xFFE9F8F1),
    accentTintStrong: Color(0xFFD5F2E4),
    accentDeep: Color(0xFF1F3A30),
    accentStripInk: Color(0xFF0A5A43),
    accentTintOpen: Color(0xFFCDEFE0),
    accentDash: Color(0xFF7FCBA8),
    debtInk: Color(0xFF8A4B12),
    debtTint: Color(0xFFFFE6D3),
    debtLine: Color(0xFFE8A878),
    debtEdge: Color(0xFFF2CFB3),
    debtDraft: Color(0xFFFFF4EC),
    debtDash: Color(0xFFE3A97A),
    projectInk: Color(0xFF33528A),
    projectDeep: Color(0xFF24406E),
    projectTint: Color(0xFFE1E8F6),
    projectLine: Color(0xFF8FA8D6),
    projectTrack: Color(0xFFE8EDF6),
    transferTint: Color(0xFFEEF2FA),
    transferEdge: Color(0xFFC6D3EC),
    transferDash: Color(0xFF9DB2DD),
    chartIn: Color(0xFF7CCFAA),
    chartOutAhead: Color(0xFFF2E3D6),
    chartInAhead: Color(0xFFDDF1E7),
    chartCompared: Color(0xFF7C8599),
    warning: Color(0xFFD99A1C),
    warningInk: Color(0xFF8A5A00),
    warningTint: Color(0xFFFCEFD2),
    warningSoft: Color(0xFFFFF8E8),
    warningSoftInk: Color(0xFF6B4A00),
    warningTrack: Color(0xFFF6E2B4),
    danger: Color(0xFFB3321A),
    dangerTint: Color(0xFFFBE3DE),
    dangerSoft: Color(0xFFFFF1ED),
    dangerDeep: Color(0xFF7C1F0C),
    dangerTrack: Color(0xFFFFD3C8),
    dangerOnInk: Color(0xFFFFB4A2),
    accentSoft: Color(0xFFF2FBF7),
    accentDone: Color(0xFFD6F5E8),
    scrim: Color(0x6B0E1320),
    veil: Color(0x1F0E1320),
    blurVeil: Color(0x520E1320),
    barShadow: Color(0x2E0E1320),
    fanShadow: Color(0x40000000),
    onMint: Color(0xFF0E1320),
    accentOnMint: Color(0xFF0A7355),
    accentOnInk: Color(0xFF5EEAB5),
    bar: Color(0xFFFFFFFF),
    barEdge: Color(0xFFDDE2EC),
    bottomBarShadow: Color(0x290E1320),
  );

  /// The dark theme, « Nuit » (SYSTEM, chosen on 29 November 2026): the night
  /// background, cards a step lighter; meaning colours keep their hue,
  /// lightened to read on it.
  static const night = KibuoPalette(
    background: Color(0xFF0E1320),
    surface: Color(0xFF181F31),
    ink: Color(0xFFEEF1F7),
    inkSecondary: Color(0xFFA4AEC2),
    inkMuted: Color(0xFF7C869B),
    line: Color(0xFF3A4560),
    lineStrong: Color(0xFF4A5672),
    track: Color(0xFF2B3550),
    fill: Color(0xFF232C43),
    fillSoft: Color(0xFF1C2438),
    mint: Color(0xFF5EEAB5),
    coin: Color(0xFFFFC247),
    accent: Color(0xFF5EEAB5),
    accentTint: Color(0xFF15302A),
    accentTintStrong: Color(0xFF1A3D33),
    accentDeep: Color(0xFF1F3A30),
    accentStripInk: Color(0xFF9BF2CF),
    accentTintOpen: Color(0xFF1F4A3D),
    accentDash: Color(0xFF3F8F6C),
    debtInk: Color(0xFFF5B58A),
    debtTint: Color(0xFF3A2A22),
    debtLine: Color(0xFFA8653A),
    debtEdge: Color(0xFF5A3A28),
    debtDraft: Color(0xFF2A2019),
    debtDash: Color(0xFF9C6A45),
    projectInk: Color(0xFFA9C0EE),
    projectDeep: Color(0xFFC7D6F5),
    projectTint: Color(0xFF22304D),
    projectLine: Color(0xFF5B74A8),
    projectTrack: Color(0xFF1E2A44),
    transferTint: Color(0xFF1B2338),
    transferEdge: Color(0xFF34436A),
    transferDash: Color(0xFF5A6E9C),
    chartIn: Color(0xFF3FA77C),
    chartOutAhead: Color(0xFF3A2E26),
    chartInAhead: Color(0xFF1C3A2F),
    chartCompared: Color(0xFF8A93A6),
    warning: Color(0xFFF2B84B),
    warningInk: Color(0xFFF2C66B),
    warningTint: Color(0xFF3A2E12),
    warningSoft: Color(0xFF2A2412),
    warningSoftInk: Color(0xFFF5D48C),
    warningTrack: Color(0xFF5A4618),
    danger: Color(0xFFFFB4A2),
    dangerTint: Color(0xFF3D1B16),
    dangerSoft: Color(0xFF2A1612),
    dangerDeep: Color(0xFFFFCABD),
    dangerTrack: Color(0xFF5A2A20),
    dangerOnInk: Color(0xFFB3321A),
    accentSoft: Color(0xFF132A24),
    accentDone: Color(0xFF1B3D33),
    scrim: Color(0x8C000000),
    veil: Color(0x4D000000),
    blurVeil: Color(0x73000000),
    barShadow: Color(0x73000000),
    fanShadow: Color(0x80000000),
    onMint: Color(0xFF0E1320),
    accentOnMint: Color(0xFF0A7355),
    accentOnInk: Color(0xFF0A7355),
    bar: Color(0xFF232C43),
    barEdge: Color(0xFF2B3550),
    bottomBarShadow: Color(0x73000000),
  );
}
