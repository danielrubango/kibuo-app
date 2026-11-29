import 'package:kibuo/domain/backup/backup_rules.dart';
import 'package:kibuo/domain/money/currency.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/overview/overview_period.dart';
import 'package:kibuo/domain/transactions/entry_total.dart';

export 'package:kibuo/domain/overview/overview_period.dart' show TimeSpan;
export 'package:kibuo/domain/transactions/entry_total.dart' show EntryKind;

/// An account as the CSV export reads it (GLOSSARY: Export; PRODUCT:
/// Export CSV, 29 November 2026).
class ExportAccount {
  const ExportAccount({
    required this.id,
    required this.name,
    required this.opening,
    required this.start,
    this.archived = false,
  });

  final String id;
  final String name;

  /// Its starting balance, in its currency.
  final Money opening;

  /// When it starts: its opening date, or an operation dated before it.
  final DateTime start;
  final bool archived;

  String get currency => opening.currency;
}

/// A saved operation or a draft, as the export reads it.
class ExportOperation {
  const ExportOperation({
    required this.id,
    required this.kind,
    required this.accountId,
    required this.date,
    required this.total,
    this.toAccountId,
    this.arrived,
    this.categoryId,
    this.note,
    this.draft = false,
    this.waitsForRate = false,
  });

  final String id;
  final EntryKind kind;

  /// For a transfer, the sending account.
  final String accountId;
  final DateTime date;

  /// What it did to its account, by the balances' one rule
  /// (`AccountRepository.moves`).
  final EntryTotal total;

  /// A transfer's receiving account, and what reached it.
  final String? toAccountId;
  final Money? arrived;

  /// None for a transfer.
  final String? categoryId;
  final String? note;
  final bool draft;

  /// A draft in another currency whose rate is still to come: nothing in
  /// its account's currency yet.
  final bool waitsForRate;
}

/// What a line of the file is.
enum ExportLineKind { opening, expense, income, transfer }

/// One line of the file: one move on one account.
class ExportLine {
  const ExportLine({
    required this.at,
    required this.kind,
    required this.account,
    this.operation,
    this.amount,
    this.fees,
    this.other,
    this.categoryId,
    this.note,
    this.draft = false,
  });

  final DateTime at;
  final ExportLineKind kind;
  final ExportAccount account;

  /// The operation it comes from; none for an account's start.
  final String? operation;

  /// What moved on [account], fees included, with its sign; none while a
  /// draft waits for its rate.
  final Money? amount;

  /// The fees, on the line of the account that paid them.
  final Money? fees;

  /// The account on the other side of a transfer.
  final ExportAccount? other;
  final String? categoryId;
  final String? note;
  final bool draft;
}

/// The periods of the export (canvas ExportCSV).
enum ExportPeriod { all, year, month, custom }

/// What [period] covers, up to the end of [now]'s day: never what is to
/// come (PRODUCT). The year and the month follow the month start day, as
/// the Aperçu does; a [custom] period is the days chosen.
TimeSpan exportSpan(
  ExportPeriod period, {
  required DateTime now,
  required int startDay,
  TimeSpan? custom,
}) {
  final end = DateTime(now.year, now.month, now.day + 1);
  final span = switch (period) {
    ExportPeriod.all => TimeSpan(DateTime(1), end),
    ExportPeriod.year => periodSpan(
      PeriodKind.year,
      now: now,
      startDay: startDay,
    ),
    ExportPeriod.month => periodSpan(
      PeriodKind.month,
      now: now,
      startDay: startDay,
    ),
    ExportPeriod.custom => custom ?? TimeSpan.days(now, now),
  };
  return span.end.isAfter(end) ? TimeSpan(span.start, end) : span;
}

/// The lines of [operations] within [span], on the [chosen] accounts (all
/// of them when empty), drafts only with [drafts]: one per move on an
/// account, a transfer on both of its own, oldest first. Each account's
/// start opens its lines when it falls within [span], unless it is zero:
/// over everything, an account's lines add up to its balance.
List<ExportLine> exportLines({
  required List<ExportAccount> accounts,
  required List<ExportOperation> operations,
  required TimeSpan span,
  Set<String> chosen = const {},
  bool drafts = false,
}) {
  final byId = {for (final a in accounts) a.id: a};
  bool kept(String? id) =>
      id != null &&
      byId.containsKey(id) &&
      (chosen.isEmpty || chosen.contains(id));
  // Sorted by time, a start before what happens at its moment, then in the
  // order given: a transfer's sending line before its receiving one.
  final lines = <(int, ExportLine)>[];
  for (final a in accounts) {
    if (a.opening.minor == 0 || !span.contains(a.start) || !kept(a.id)) {
      continue;
    }
    lines.add((
      -1,
      ExportLine(
        at: a.start,
        kind: ExportLineKind.opening,
        account: a,
        amount: a.opening,
      ),
    ));
  }
  for (final (i, o) in operations.indexed) {
    if ((o.draft && !drafts) || !span.contains(o.date)) continue;
    final kind = switch (o.kind) {
      EntryKind.expense => ExportLineKind.expense,
      EntryKind.income => ExportLineKind.income,
      EntryKind.transfer => ExportLineKind.transfer,
    };
    final to = byId[o.toAccountId];
    if (kept(o.accountId)) {
      final fees = o.total.fees;
      lines.add((
        2 * i,
        ExportLine(
          at: o.date,
          kind: kind,
          account: byId[o.accountId]!,
          operation: o.id,
          amount: o.waitsForRate
              ? null
              : Money(o.total.balanceChange, o.total.total.currency),
          fees: fees.minor == 0 ? null : fees,
          other: to,
          categoryId: o.categoryId,
          note: o.note,
          draft: o.draft,
        ),
      ));
    }
    final arrived = o.arrived;
    if (o.kind == EntryKind.transfer && arrived != null && kept(to?.id)) {
      lines.add((
        2 * i + 1,
        ExportLine(
          at: o.date,
          kind: kind,
          account: to!,
          operation: o.id,
          amount: arrived,
          other: byId[o.accountId],
          note: o.note,
          draft: o.draft,
        ),
      ));
    }
  }
  lines.sort((a, b) {
    final byTime = a.$2.at.compareTo(b.$2.at);
    return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
  });
  return [for (final (_, line) in lines) line];
}

/// How many operations [lines] hold: a transfer's two lines are one, and
/// an account's start is none.
int operationCount(Iterable<ExportLine> lines) => {
  for (final l in lines)
    if (l.operation != null) l.operation,
}.length;

/// How a file's figures are written: in French, « ; » between columns and
/// a decimal comma, as Excel in French reads them; in English, « , » and a
/// decimal point.
class CsvStyle {
  const CsvStyle._(this.separator, this.decimal);

  static const french = CsvStyle._(';', ',');
  static const english = CsvStyle._(',', '.');

  /// The style of the app's language.
  static CsvStyle of(String language) => language == 'fr' ? french : english;

  final String separator;
  final String decimal;
}

/// The words of a file, in the app's language.
class CsvWords {
  const CsvWords({
    required this.date,
    required this.time,
    required this.type,
    required this.account,
    required this.category,
    required this.subcategory,
    required this.amount,
    required this.currency,
    required this.fees,
    required this.otherAccount,
    required this.amountInMain,
    required this.note,
    required this.status,
    required this.expense,
    required this.income,
    required this.transfer,
    required this.opening,
    required this.draft,
  });

  // The columns.
  final String date;
  final String time;
  final String type;
  final String account;
  final String category;
  final String subcategory;
  final String amount;
  final String currency;
  final String fees;
  final String otherAccount;

  /// « Montant en CDF ».
  final String amountInMain;
  final String note;
  final String status;

  // The types, and a draft's status.
  final String expense;
  final String income;
  final String transfer;
  final String opening;
  final String draft;
}

/// [money] as a spreadsheet reads a number: its sign, no space, no
/// symbol, and its decimals when its currency shows them, or when it has
/// some all the same (a stored amount is never rounded away).
String csvAmount(Money money, CurrencyInfo currency, CsvStyle style) {
  final digits = currency.digits;
  final sign = money.minor < 0 ? '-' : '';
  final minor = money.minor.abs();
  if (digits == 0) return '$sign$minor';
  final unit = [1, 10, 100, 1000, 10000][digits];
  final whole = minor ~/ unit;
  final rest = minor % unit;
  if (!currency.usesDecimals && rest == 0) return '$sign$whole';
  return '$sign$whole${style.decimal}${rest.toString().padLeft(digits, '0')}';
}

/// The file: its columns, then one row per line, in UTF-8 with the mark
/// Excel needs to read accents, rows ended by CRLF. « Montant en … » is
/// at the latest rate, as in the Aperçu, and empty without one. The note
/// column comes with [notes], the status one with [drafts].
String exportCsv(
  List<ExportLine> lines, {
  required CsvStyle style,
  required CsvWords words,
  required CurrencyInfo main,
  required CurrencyInfo Function(String code) currency,
  required ExchangeRate? Function(String code) rateFor,
  required ({String name, String? sub})? Function(String id) category,
  required bool notes,
  required bool drafts,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  String amount(Money? m) =>
      m == null ? '' : csvAmount(m, currency(m.currency), style);
  Money? inMain(Money? m) {
    if (m == null || m.currency == main.code) return m;
    return rateFor(m.currency)?.convert(m, to: main);
  }

  final out = StringBuffer('﻿');
  void row(List<String> cells) {
    out
      ..write(cells.join(style.separator))
      ..write('\r\n');
  }

  String text(String? s) => _cell(s ?? '', style.separator);
  row([
    for (final w in [
      words.date,
      words.time,
      words.type,
      words.account,
      words.category,
      words.subcategory,
      words.amount,
      words.currency,
      words.fees,
      words.otherAccount,
      words.amountInMain,
      if (notes) words.note,
      if (drafts) words.status,
    ])
      text(w),
  ]);
  for (final l in lines) {
    final at = l.at;
    final c = l.categoryId == null ? null : category(l.categoryId!);
    row([
      '${at.year}-${two(at.month)}-${two(at.day)}',
      '${two(at.hour)}:${two(at.minute)}',
      text(switch (l.kind) {
        ExportLineKind.opening => words.opening,
        ExportLineKind.expense => words.expense,
        ExportLineKind.income => words.income,
        ExportLineKind.transfer => words.transfer,
      }),
      text(l.account.name),
      text(c?.name),
      text(c?.sub),
      amount(l.amount),
      l.account.currency,
      amount(l.fees),
      text(l.other?.name),
      amount(inMain(l.amount)),
      if (notes) text(l.note),
      if (drafts) l.draft ? text(words.draft) : '',
    ]);
  }
  return out.toString();
}

/// A text cell: an apostrophe before what a spreadsheet would run as a
/// formula (=, +, -, @), and quotes around what holds the separator, a
/// quote or a new line, its quotes doubled (RFC 4180).
String _cell(String s, String separator) {
  final safe = s.startsWith(RegExp('[=+\\-@\t\r]')) ? "'$s" : s;
  return safe.contains(separator) ||
          safe.contains('"') ||
          safe.contains('\n') ||
          safe.contains('\r')
      ? '"${safe.replaceAll('"', '""')}"'
      : safe;
}

/// « kibuo-2026-11-29-1930.csv », named like a backup.
String exportFileName(DateTime at) =>
    backupFileName(at).replaceFirst(RegExp(r'\.kibuo$'), '.csv');
