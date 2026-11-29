import 'package:intl/intl.dart';
import 'package:kibuo/domain/calendar.dart';
import 'package:kibuo/domain/overview/overview_choice.dart';
import 'package:kibuo/domain/overview/overview_period.dart';
import 'package:kibuo/domain/transactions/budget_period.dart';
import 'package:kibuo/l10n/app_localizations.dart';

String _cap(String t) => capitalized(t);

/// [t] with its first letter in capitals.
String capitalized(String t) =>
    t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// « 1er nov. », not « 1 nov. », in French.
String withFirst(String text, DateTime day, String lang) =>
    lang == 'fr' && day.day == 1
    ? text.replaceFirst(RegExp(r'(?<![0-9A-Za-z])1(?![0-9])'), '1er')
    : text;

/// « 1er sept. 2026 »: a day of « Du » and « Au », in the Aperçu's
/// custom period and the CSV export's.
String shortDay(DateTime day, String lang) =>
    withFirst(DateFormat.yMMMd(lang).format(day), day, lang);

/// The period on an enlarged tile (canvas TuileDepenseA): a month of this
/// year by its name alone, as said inside a line (« novembre »), else as
/// in the header.
String tilePeriodName(
  AppLocalizations l,
  String lang,
  PeriodKind kind,
  int offset,
  TimeSpan span, {
  required DateTime now,
}) {
  if (kind == PeriodKind.month) {
    final named = DateTime(span.lastDay.year, span.lastDay.month);
    return named.year == now.year
        ? DateFormat.MMMM(lang).format(named)
        : DateFormat.yMMMM(lang).format(named);
  }
  return periodLabel(l, lang, kind, offset, span);
}

/// Over which time the worth (or an account) changed: « ce mois-ci »,
/// « en octobre »… (PRODUCT, Patrimoine tab, 27 November 2026).
String worthWhen(
  AppLocalizations l,
  String lang,
  PeriodKind kind,
  int offset,
  TimeSpan span, {
  required bool running,
}) {
  final last = span.lastDay;
  return switch (kind) {
    PeriodKind.month when running => l.worthWhen('thisMonth'),
    PeriodKind.month => l.worthIn(
      DateFormat.MMMM(lang).format(DateTime(last.year, last.month)),
    ),
    PeriodKind.year when running => l.worthWhen('thisYear'),
    PeriodKind.year => l.worthIn('${last.year}'),
    PeriodKind.today when offset == 0 => l.worthWhen('today'),
    PeriodKind.today || PeriodKind.yesterday => l.worthWhen('yesterday'),
    PeriodKind.last24Hours => l.worthWhen('day24'),
    PeriodKind.last7Days => l.worthWhen('week'),
    PeriodKind.custom => l.worthWhen('other'),
  };
}

/// A chip of the « Période » sheet.
String kindName(AppLocalizations l, PeriodKind kind) => switch (kind) {
  PeriodKind.today => l.overviewKindToday,
  PeriodKind.yesterday => l.overviewKindYesterday,
  PeriodKind.last24Hours => l.overviewKind24h,
  PeriodKind.last7Days => l.overviewKind7Days,
  PeriodKind.month => l.overviewKindMonth,
  PeriodKind.year => l.overviewKindYear,
  PeriodKind.custom => l.overviewKindCustom,
};

String groupingName(AppLocalizations l, Grouping g) => switch (g) {
  Grouping.hour => l.overviewByHour,
  Grouping.day => l.overviewByDay,
  Grouping.week => l.overviewByWeek,
  Grouping.month => l.overviewByMonth,
};

String comparisonName(AppLocalizations l, Comparison c) => switch (c) {
  Comparison.previous => l.overviewComparePrevious,
  Comparison.next => l.overviewCompareNext,
  Comparison.current => l.overviewCompareCurrent,
  Comparison.none => l.overviewCompareNone,
};

String comparedAsName(AppLocalizations l, ComparedAs c) => switch (c) {
  ComparedAs.curve => l.overviewCurve,
  ComparedAs.sticks => l.overviewSticks,
};

/// The period in the header and in the legend (canvas ApercuP2):
/// « Aujourd’hui », « Hier », « dim. 22 nov. », « Dernières 24 h »,
/// « Jusqu’au 11 nov., 15 h », « 7 derniers jours », « 30 oct. – 5 nov. »,
/// « Novembre 2026 », « 2026 », « 1 sept. – 12 nov. 2026 ».
String periodLabel(
  AppLocalizations l,
  String lang,
  PeriodKind kind,
  int offset,
  TimeSpan span,
) {
  String day(DateTime d) => DateFormat.MMMd(lang).format(d);
  String weekday(DateTime d) => DateFormat.MMMEd(lang).format(d);
  switch (kind) {
    case PeriodKind.today:
      if (offset == 0) return l.overviewKindToday;
      if (offset == -1) return l.overviewKindYesterday;
      return weekday(span.start);
    case PeriodKind.yesterday:
      return offset == 0 ? l.overviewKindYesterday : weekday(span.start);
    case PeriodKind.last24Hours:
      if (offset == 0) return l.overviewLast24h;
      final last = span.end.subtract(const Duration(hours: 1));
      return l.overviewUntil(day(last), last.hour);
    case PeriodKind.last7Days:
      if (offset == 0) return l.overviewLast7Days;
      return l.overviewRange(day(span.start), day(span.lastDay));
    case PeriodKind.month:
      // The month the period ends in names it, as in Opérations.
      final named = DateTime(span.lastDay.year, span.lastDay.month);
      return _cap(DateFormat.yMMMM(lang).format(named));
    case PeriodKind.year:
      return '${span.lastDay.year}';
    case PeriodKind.custom:
      final first = span.start;
      final last = span.lastDay;
      return l.overviewRange(
        first.year == last.year
            ? day(first)
            : DateFormat.yMMMd(lang).format(first),
        DateFormat.yMMMd(lang).format(last),
      );
  }
}

/// What is written under bar [i], or null: every 6 hours, a day number
/// every few days (the weekday over 7 days), the weeks « S1 »…, the months
/// by their initial over a year and their short name otherwise.
String? barMark(
  AppLocalizations l,
  String lang,
  PeriodKind kind,
  Grouping grouping,
  List<TimeSpan> bars,
  int i, {
  required int startDay,
}) {
  final n = bars.length;
  final start = bars[i].start;
  switch (grouping) {
    case Grouping.hour:
      return start.hour % 6 == 0 ? l.overviewHourMark(start.hour) : null;
    case Grouping.day:
      if (kind == PeriodKind.last7Days) {
        return DateFormat.E(lang).format(start).replaceAll('.', '');
      }
      if (n <= 31) return i % 5 == 0 ? '${start.day}' : null;
      // Longer than a month: the 1st of each month, with its name
      // (« 1 oct. »), and the first day when no 1st comes soon after it.
      if (start.day == 1) return DateFormat.MMMd(lang).format(start);
      final firstSoon = bars.take(8).any((b) => b.start.day == 1);
      return i == 0 && !firstSoon ? DateFormat.MMMd(lang).format(start) : null;
    case Grouping.week:
      final step = n <= 11 ? 1 : 4;
      return i % step == 0 ? l.overviewWeekMark(i + 1) : null;
    case Grouping.month:
      final named = BudgetPeriod.containing(start, startDay: startDay).month;
      if (n > 6 && n <= 12) {
        return DateFormat.MMMM(lang).format(named)[0].toUpperCase();
      }
      final step = n <= 6 ? 1 : (n / 6).ceil();
      return i % step == 0 ? DateFormat.MMM(lang).format(named) : null;
  }
}

/// Days under a curve: « 1er · 12 nov. · 30 » while it runs, « 1er ·
/// 30 nov. » once over (canvas TuileDepenseA, TuileDepenseA3).
List<String> dayAxis(
  AppLocalizations l,
  String lang,
  DateTime first,
  DateTime last,
  DateTime? today,
) {
  String day(DateTime d) => withFirst(DateFormat.MMMd(lang).format(d), d, lang);
  final middle =
      today != null &&
      calendarDays(first, today) > 0 &&
      calendarDays(today, last) > 0;
  final same = first.year == last.year && first.month == last.month;
  return [
    same ? l.enlAxisDay(first.day) : day(first),
    if (middle) day(today),
    same && middle ? '${last.day}' : day(last),
  ];
}

/// The marks under a curve of [bars]: its start, [today] while it runs, its
/// end, as hours, days or months by [grouping].
List<String> curveAxis(
  AppLocalizations l,
  String lang,
  List<TimeSpan> bars,
  Grouping grouping, {
  required int startDay,
  DateTime? today,
}) {
  final first = bars.first.start;
  final last = bars.last.start;
  if (grouping == Grouping.day) return dayAxis(l, lang, first, last, today);
  String mark(DateTime d) => switch (grouping) {
    Grouping.hour => l.overviewHourMark(d.hour),
    Grouping.month => DateFormat.MMM(
      lang,
    ).format(BudgetPeriod.containing(d, startDay: startDay).month),
    _ => withFirst(DateFormat.MMMd(lang).format(d), d, lang),
  };
  final at = today == null ? -1 : bars.indexWhere((b) => b.contains(today));
  return [
    mark(first),
    if (at > 0 && at < bars.length - 1) mark(today!),
    mark(last),
  ];
}
