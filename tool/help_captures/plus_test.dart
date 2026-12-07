// The help's images of Plus, of « Mettre de côté » for a project (canvas
// AideA1) and of a currency's rate (canvas AideA2). See harness.dart.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/ui/settings/currency_screens.dart';
import 'package:kibuo/ui/shell/app_shell.dart';
import 'package:kibuo/ui/start/data_gate.dart';

import 'harness.dart';

void main() {
  setUpHelp('plus');

  testWidgets('Plus, then a project and « Mettre de côté »', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await snap(tester, 'plus');
    // Every line an answer starts from, the finger beside its name.
    for (final (key, label) in [
      ('accounts', l.accountsTitle),
      ('budgets', l.budgetsTitle),
      ('projects', l.projectsTitle),
      ('debts', l.debtsTitle),
      ('recurrences', l.recurrencesTitle),
      ('settings', l.plusSettings),
      ('backup', l.moreBackup),
    ]) {
      finger(tester, 'plus.$key', find.text(label), x: 230);
    }

    await tester.tap(find.text(l.projectsTitle).last);
    await wait(tester);
    await snap(tester, 'projects');
    finger(tester, 'projects.putAside', find.textContaining(l.projectPutAside));
    await tester.tap(find.textContaining(l.projectPutAside).first);
    await wait(tester);
    await snap(tester, 'project-sheet');
    finger(
      tester,
      'projectSheet.putAside',
      find.text(l.projectPutAside),
      x: 290,
    );
  });

  testWidgets('The rate of a currency', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'taux');
    addTearDown(db.close);
    var now = DateTime.utc(2026, 11, 3, 9);
    final repo = CurrencyRepository(db, now: () => now);
    await repo.ensurePrimaryCurrency('CD');
    await repo.addCurrency('USD');
    await repo.setRate('USD', 'CDF', RateValue.parse('2800'));
    now = DateTime.utc(2026, 12, 5, 9);
    await showScreen(tester, CurrenciesScreen(repository: repo));
    await tester.tap(find.textContaining('USD').first);
    await tester.pumpAndSettle();
    await typeDigits(tester, '2850');
    await snap(tester, 'rate-sheet');
  });
}
