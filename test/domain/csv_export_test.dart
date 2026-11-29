import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/domain/export/csv_export.dart';
import 'package:kibuo/domain/money/currency.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/transactions/entry_total.dart';

/// The CSV export (PRODUCT: Export CSV, 29 November 2026): one line per
/// move on an account, each account's start when it falls in the period,
/// and figures a spreadsheet reads as numbers.
void main() {
  final cdf = currencyOf('CDF');
  final usd = currencyOf('USD');
  // 1 $ = 2 750 FC.
  final rate = ExchangeRate(
    base: 'USD',
    quote: 'CDF',
    value: RateValue.parse('2750'),
  );

  final cca = ExportAccount(
    id: 'cca',
    name: 'CCa',
    opening: const Money(5000000, 'CDF'),
    start: DateTime(2026, 9, 1, 8),
  );
  final poche = ExportAccount(
    id: 'poche',
    name: 'Poche',
    opening: const Money(0, 'USD'),
    start: DateTime(2026, 11, 1),
  );
  final accounts = [cca, poche];

  ExportOperation expense(
    String id,
    DateTime date,
    int minor, {
    String account = 'cca',
    String currency = 'CDF',
    int fees = 0,
    String? note,
    bool draft = false,
    bool waitsForRate = false,
  }) => ExportOperation(
    id: id,
    kind: EntryKind.expense,
    accountId: account,
    date: date,
    total: EntryTotal(
      kind: EntryKind.expense,
      converted: Money(minor, currency),
      fees: Money(fees, currency),
    ),
    categoryId: 'internet',
    note: note,
    draft: draft,
    waitsForRate: waitsForRate,
  );

  ExportOperation income(String id, DateTime date, int minor, {int fees = 0}) =>
      ExportOperation(
        id: id,
        kind: EntryKind.income,
        accountId: 'cca',
        date: date,
        total: EntryTotal(
          kind: EntryKind.income,
          converted: Money(minor, 'CDF'),
          fees: Money(fees, 'CDF'),
        ),
        categoryId: 'salary',
      );

  // 56 000 FC sent from CCa with 1 000 FC of fees; 20 $ reached Poche.
  final transfer = ExportOperation(
    id: 'move',
    kind: EntryKind.transfer,
    accountId: 'cca',
    toAccountId: 'poche',
    date: DateTime(2026, 11, 28, 10),
    total: const EntryTotal(
      kind: EntryKind.transfer,
      converted: Money(5600000, 'CDF'),
      fees: Money(100000, 'CDF'),
    ),
    arrived: const Money(2000, 'USD'),
  );

  final everything = exportSpan(
    ExportPeriod.all,
    now: DateTime(2026, 11, 29, 19, 30),
    startDay: 1,
  );

  int sumOf(List<ExportLine> lines, String account) => lines
      .where((l) => l.account.id == account)
      .fold(0, (sum, l) => sum + (l.amount?.minor ?? 0));

  test('a transfer makes two lines, one per account, and one operation', () {
    final lines = exportLines(
      accounts: accounts,
      operations: [transfer],
      span: everything,
    );
    final moves = lines.where((l) => l.kind == ExportLineKind.transfer);
    expect(
      [for (final l in moves) (l.account.id, l.amount, l.fees, l.other?.id)],
      [
        (
          'cca',
          const Money(-5700000, 'CDF'),
          const Money(100000, 'CDF'),
          'poche',
        ),
        ('poche', const Money(2000, 'USD'), null, 'cca'),
      ],
    );
    expect(operationCount(lines), 1);
  });

  test("each account's start opens its lines in the period, unless it is "
      'zero; with everything, the lines add up to the balance', () {
    final ops = [
      expense('net', DateTime(2026, 11, 18, 0, 33), 1000000, fees: 5000),
      income('pay', DateTime(2026, 11, 25, 8), 15000000, fees: 20000),
      transfer,
    ];
    final all = exportLines(
      accounts: accounts,
      operations: ops,
      span: everything,
    );
    // CCa starts first; Poche starts at zero: no line.
    expect(all.first.kind, ExportLineKind.opening);
    expect(all.first.account.id, 'cca');
    expect(all.first.at, DateTime(2026, 9, 1, 8));
    expect(all.where((l) => l.kind == ExportLineKind.opening).length, 1);
    // 50 000 − 10 050 + 149 800 − 57 000 = 132 750 FC.
    expect(sumOf(all, 'cca'), 13275000);
    expect(sumOf(all, 'poche'), 2000);
    expect(operationCount(all), 3, reason: 'a start is no operation');

    // November: CCa started in September.
    final november = exportLines(
      accounts: accounts,
      operations: ops,
      span: exportSpan(
        ExportPeriod.month,
        now: DateTime(2026, 11, 29, 19, 30),
        startDay: 1,
      ),
    );
    expect(november.where((l) => l.kind == ExportLineKind.opening), isEmpty);
  });

  test(
    'drafts only when asked; a draft waiting for its rate has no amount',
    () {
      final ops = [
        expense('done', DateTime(2026, 11, 20, 9), 300000),
        expense('draft', DateTime(2026, 11, 21, 9), 400000, draft: true),
        expense(
          'waits',
          DateTime(2026, 11, 22, 9),
          0,
          draft: true,
          waitsForRate: true,
        ),
      ];
      final without = exportLines(
        accounts: accounts,
        operations: ops,
        span: everything,
      );
      expect(operationCount(without), 1);

      final withDrafts = exportLines(
        accounts: accounts,
        operations: ops,
        span: everything,
        drafts: true,
      );
      expect(operationCount(withDrafts), 3);
      final byId = {for (final l in withDrafts) l.operation: l};
      expect(byId['done']!.draft, isFalse);
      expect(byId['draft']!.draft, isTrue);
      expect(byId['draft']!.amount, const Money(-400000, 'CDF'));
      expect(byId['waits']!.amount, isNull);
    },
  );

  test("the chosen accounts only: a transfer keeps the chosen side's line, "
      'and still counts', () {
    final lines = exportLines(
      accounts: accounts,
      operations: [
        expense('net', DateTime(2026, 11, 18, 0, 33), 1000000),
        transfer,
      ],
      span: everything,
      chosen: {'poche'},
    );
    expect(
      [for (final l in lines) (l.account.id, l.kind)],
      [('poche', ExportLineKind.transfer)],
    );
    expect(operationCount(lines), 1);
  });

  test('the period runs to midnight; an operation at midnight goes to the '
      'next day', () {
    final now = DateTime(2026, 12, 3, 10);
    final ops = [
      expense('last', DateTime(2026, 11, 30, 23, 59), 100000),
      expense('midnight', DateTime(2026, 12, 1), 200000),
    ];
    final december = exportLines(
      accounts: accounts,
      operations: ops,
      span: exportSpan(ExportPeriod.month, now: now, startDay: 1),
    );
    expect([for (final l in december) l.operation], ['midnight']);
  });

  test('this month and this year follow the month start, across the year', () {
    // From the 25th, on 28 December 2026: January 2027 has begun.
    final now = DateTime(2026, 12, 28, 10);
    final month = exportSpan(ExportPeriod.month, now: now, startDay: 25);
    expect(month.start, DateTime(2026, 12, 25));
    // Up to today, not the period's end.
    expect(month.end, DateTime(2026, 12, 29));
    final year = exportSpan(ExportPeriod.year, now: now, startDay: 25);
    expect(year.start, DateTime(2026, 12, 25));
    expect(year.end, DateTime(2026, 12, 29));

    final custom = exportSpan(
      ExportPeriod.custom,
      now: now,
      startDay: 25,
      custom: TimeSpan.days(DateTime(2026, 12, 1), DateTime(2027, 1, 15)),
    );
    expect(custom.start, DateTime(2026, 12, 1));
    expect(custom.end, DateTime(2026, 12, 29), reason: 'never past today');
  });

  group('the file', () {
    const words = CsvWords(
      date: 'Date',
      time: 'Heure',
      type: 'Type',
      account: 'Compte',
      category: 'Catégorie',
      subcategory: 'Sous-catégorie',
      amount: 'Montant',
      currency: 'Devise',
      fees: 'Frais',
      otherAccount: 'Autre compte',
      amountInMain: 'Montant en CDF',
      note: 'Note',
      status: 'Statut',
      expense: 'Dépense',
      income: 'Revenu',
      transfer: 'Transfert',
      opening: 'Solde de départ',
      draft: 'Brouillon',
    );

    String csv(
      List<ExportLine> lines, {
      CsvStyle style = CsvStyle.french,
      bool notes = true,
      bool drafts = false,
      CurrencyInfo? main,
      Map<String, ExchangeRate> rates = const {},
    }) => exportCsv(
      lines,
      style: style,
      words: words,
      main: main ?? cdf,
      currency: (code) => code == 'CDF' ? cdf : currencyOf(code),
      rateFor: (code) => rates[code],
      category: (id) => switch (id) {
        'internet' => (name: 'Communication', sub: 'Internet'),
        'salary' => (name: 'Salaire', sub: null),
        _ => null,
      },
      notes: notes,
      drafts: drafts,
    );

    List<String> rows(String text) {
      expect(text.startsWith('﻿'), isTrue, reason: 'UTF-8 for Excel');
      expect(text.endsWith('\r\n'), isTrue);
      return text.substring(1).split('\r\n')..removeLast();
    }

    test('in French: « ; » and a decimal comma, signs, fees, the other '
        'account, the main currency at the latest rate', () {
      final lines = exportLines(
        accounts: accounts,
        operations: [
          expense(
            'net',
            DateTime(2026, 11, 18, 0, 33),
            1000000,
            fees: 5000,
            note: 'Forfait',
          ),
          transfer,
        ],
        span: everything,
      );
      expect(rows(csv(lines, rates: {'USD': rate})), [
        'Date;Heure;Type;Compte;Catégorie;Sous-catégorie;Montant;Devise;'
            'Frais;Autre compte;Montant en CDF;Note',
        '2026-09-01;08:00;Solde de départ;CCa;;;50000;CDF;;;50000;',
        '2026-11-18;00:33;Dépense;CCa;Communication;Internet;-10050;CDF;50;;'
            '-10050;Forfait',
        '2026-11-28;10:00;Transfert;CCa;;;-57000;CDF;1000;Poche;-57000;',
        '2026-11-28;10:00;Transfert;Poche;;;20,00;USD;;CCa;55000;',
      ]);
    });

    test('in English: « , » and a decimal point; no rate, no main amount', () {
      final lines = exportLines(
        accounts: accounts,
        operations: [transfer],
        span: everything,
        chosen: {'poche'},
      );
      expect(rows(csv(lines, style: CsvStyle.english, notes: false)), [
        'Date,Heure,Type,Compte,Catégorie,Sous-catégorie,Montant,Devise,'
            'Frais,Autre compte,Montant en CDF',
        '2026-11-28,10:00,Transfert,Poche,,,20.00,USD,,CCa,',
      ]);
    });

    test('amounts: their cents when the currency shows them, or when they '
        'have some; never a space or a symbol', () {
      final style = CsvStyle.french;
      expect(csvAmount(const Money(1000000, 'CDF'), cdf, style), '10000');
      expect(csvAmount(const Money(-1000050, 'CDF'), cdf, style), '-10000,50');
      expect(csvAmount(const Money(2000, 'USD'), usd, style), '20,00');
      expect(csvAmount(const Money(-5, 'USD'), usd, style), '-0,05');
      expect(
        csvAmount(const Money(123456789, 'USD'), usd, CsvStyle.english),
        '1234567.89',
      );
      expect(
        csvAmount(const Money(1500, 'JPY'), currencyOf('JPY'), style),
        '1500',
      );
    });

    test('drafts marked « Brouillon »; a draft waiting for its rate shows no '
        'amount', () {
      final lines = exportLines(
        accounts: accounts,
        operations: [
          expense('done', DateTime(2026, 11, 20, 9), 300000),
          expense('draft', DateTime(2026, 11, 21, 9), 400000, draft: true),
          expense(
            'waits',
            DateTime(2026, 11, 22, 9),
            0,
            fees: 1000,
            draft: true,
            waitsForRate: true,
          ),
        ],
        span: exportSpan(
          ExportPeriod.month,
          now: DateTime(2026, 11, 29),
          startDay: 1,
        ),
        drafts: true,
      );
      expect(rows(csv(lines, notes: false, drafts: true)).skip(1), [
        '2026-11-20;09:00;Dépense;CCa;Communication;Internet;-3000;CDF;;;-3000;',
        '2026-11-21;09:00;Dépense;CCa;Communication;Internet;-4000;CDF;;;-4000;'
            'Brouillon',
        '2026-11-22;09:00;Dépense;CCa;Communication;Internet;;CDF;10;;;'
            'Brouillon',
      ]);
    });

    test('a text a spreadsheet would run gets an apostrophe; separators, '
        'quotes and new lines stay inside quotes', () {
      ExportLine noted(String note) => exportLines(
        accounts: accounts,
        operations: [expense('n', DateTime(2026, 11, 18, 9), 100, note: note)],
        span: everything,
      ).last;
      String noteOf(String note) =>
          csv([noted(note)])
              .substring(1)
              .split('\r\n')[1]
              .split(';CDF;;;-1;')
              .last;
      expect(noteOf('=SOMME(A1:A9)'), "'=SOMME(A1:A9)");
      expect(noteOf('+243 81 000 0000'), "'+243 81 000 0000");
      expect(noteOf('@Patrick'), "'@Patrick");
      expect(noteOf('Taxi; retour'), '"Taxi; retour"');
      expect(noteOf('Il a dit "oui"'), '"Il a dit ""oui"""');
      expect(
        csv([noted('Taxi\nretour')]).contains(';-1;"Taxi\nretour"\r\n'),
        isTrue,
      );
      // An account's name too.
      final odd = ExportAccount(
        id: 'odd',
        name: '-Épargne',
        opening: const Money(100, 'CDF'),
        start: DateTime(2026, 11, 1),
      );
      final line = exportLines(
        accounts: [odd],
        operations: const [],
        span: everything,
      ).single;
      expect(csv([line]).contains(";'-Épargne;"), isTrue);
    });
  });

  test('the file is named after the moment: kibuo-2026-11-29-1930.csv', () {
    expect(
      exportFileName(DateTime(2026, 11, 29, 19, 30)),
      'kibuo-2026-11-29-1930.csv',
    );
  });
}
