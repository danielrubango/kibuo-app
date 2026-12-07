// The help's images of a new debt (Plus › Dettes et créances), of
// Sauvegarde and its export in CSV, of a new phone restoring the backup,
// and of « Début du mois ». See harness.dart.
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/shell/app_shell.dart';
import 'package:kibuo/ui/start/data_gate.dart';
import 'package:kibuo/ui/start/first_launch.dart';

import 'harness.dart';

void main() {
  setUpHelp('backup');

  testWidgets('Dettes et créances, then a new debt', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    // The list's two-step guide was seen at its first visit.
    await tester.runAsync(() => HintStore(world.db).debtsCoachDone());
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await tester.tap(find.text(l.debtsTitle).last);
    await wait(tester);
    await snap(tester, 'debts');
    finger(
      tester,
      'debts.new',
      find.text(l.debtNewOwe),
      x: _beside(tester, find.text(l.debtNewOwe)),
    );

    // « Nouvelle dette »: a name, an amount, a due date a week away; the
    // money came on M-Pesa, as proposed.
    await tester.tap(find.text(l.debtNewOwe));
    await wait(tester);
    await tester.enterText(find.byType(TextField).first, 'Grace');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 2);
    await tester.tap(find.text(l.entryAmount));
    await wait(tester, 4);
    await typeDigits(tester, '25000');
    await tester.tap(find.text(l.keypadDone));
    await wait(tester);
    await tester.tap(find.text(l.debtsNoDue));
    await wait(tester, 4);
    final calendar = find.byType(DatePickerDialog);
    await tester.tap(
      find.text(
        MaterialLocalizations.of(tester.element(calendar)).okButtonLabel,
      ),
    );
    await wait(tester);
    await snap(tester, 'debt-new');
    finger(
      tester,
      'debtNew.save',
      find.text(l.entrySave),
      x: _beside(tester, find.text(l.entrySave)),
    );
  });

  testWidgets('Sauvegarde, its export, then a new phone', (tester) async {
    quietPlugins(tester);
    final phone = _Phone(tester);
    addTearDown(phone.forget);
    final world = await exampleWorld(tester);
    // kibuo as on the phone: KibuoRestore above it, so Sauvegarde shows
    // « Restaurer une sauvegarde » too.
    await showScreen(
      tester,
      KibuoData(
        database: world.db,
        child: KibuoRestore(replace: (_) async {}, child: const AppShell()),
      ),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await tester.tap(find.text(l.moreBackup).last);
    await wait(tester);
    await snap(tester, 'backup');
    finger(
      tester,
      'backup.now',
      find.text(l.backupNow),
      x: _beside(tester, find.text(l.backupNow)),
    );
    finger(tester, 'backup.export', find.text(l.exportTitle));

    // « Exporter en CSV »: this month's operations, all accounts.
    await tester.tap(find.text(l.exportTitle));
    await wait(tester);
    await snap(tester, 'export');
    final counts = {for (var n = 1; n < 1000; n++) l.exportButton(n)};
    final export = find.byWidgetPredicate(
      (w) => w is Text && counts.contains(w.data),
    );
    finger(tester, 'export.export', export, x: _beside(tester, export));
    await tester.tap(find.text(l.cancel));
    await wait(tester);

    // « Sauvegarder maintenant », « Sauvegarder » in its sheet (not shown),
    // then « Sauvegarde faite » as soon as it rises: it closes by itself.
    await tester.tap(find.text(l.backupNow));
    await wait(tester);
    await tester.tap(find.text(l.backupSave));
    await _until(tester, () => find.text(l.backupDone).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 100));
    await snap(tester, 'backup-done');
    finger(
      tester,
      'backupDone.send',
      find.text(l.backupSendCopy),
      x: _beside(tester, find.text(l.backupSendCopy)),
    );
    // Closed: kibuo forgets its own copy.
    await tester.tap(find.byTooltip(_close(tester)).last);
    await wait(tester, 4);

    // The new phone: kibuo just installed, its vault empty; the copy sent
    // is the file chosen.
    phone.newPhone();
    final fresh = KibuoDatabase(NativeDatabase.memory(), deviceId: 'nouveau');
    addTearDown(fresh.close);
    await showScreen(
      tester,
      KibuoData(
        database: fresh,
        child: KibuoRestore(
          replace: (_) async {},
          child: const FirstLaunchGate(child: AppShell()),
        ),
      ),
    );
    await snap(tester, 'welcome');
    finger(tester, 'welcome.backup', find.text(l.startRestoreLink));
    await tester.tap(find.text(l.startRestoreLink));
    // Opened at once, without a password: its content shown.
    await _until(tester, () {
      final restore = find.widgetWithText(KibuoButton, l.startRestoreAction);
      return restore.evaluate().isNotEmpty &&
          tester.widget<KibuoButton>(restore).onPressed != null;
    });
    await snap(tester, 'welcome-restore');
    finger(
      tester,
      'welcomeRestore.restore',
      find.text(l.startRestoreAction),
      x: _beside(tester, find.text(l.startRestoreAction)),
    );
    // Closed: its opened copy goes.
    await tester.tap(find.text(l.cancel));
    await wait(tester, 4);
  });

  testWidgets('Début du mois, on the 25th', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await tester.tap(find.text(l.plusSettings).last);
    await wait(tester);
    await tester.ensureVisible(find.text(l.monthStart));
    await tester.tap(find.text(l.monthStart));
    await wait(tester);
    // The wheel turned to the 25th, as a finger would.
    final wheel = tester.widget<ListWheelScrollView>(
      find.byType(ListWheelScrollView),
    );
    (wheel.controller! as FixedExtentScrollController).jumpToItem(24);
    await wait(tester);
    await snap(tester, 'month-start');
  });
}

/// Across, beside the label of a wide button: at 290, or past a longer
/// label, so it stays readable.
double _beside(WidgetTester tester, Finder label) =>
    math.max(290, tester.getRect(label.first).right + 32);

/// The sheet's ✕, by the words the phone reads for it.
String _close(WidgetTester tester) =>
    MaterialLocalizations.of(tester.element(find.byType(Scaffold).first))
        .closeButtonTooltip;

/// Lets the screen run until [done]: a file written or read, an isolate,
/// all outside the test's clock.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await wait(tester, 1);
  }
  expect(done(), isTrue);
}

/// The phone's side of a backup: its vault in memory, the folder
/// « Téléchargements/Kibuo » already chosen and within reach, kibuo's own
/// folder, and the copy that reaches the new phone.
class _Phone {
  _Phone(WidgetTester tester) {
    Directory('${_files.path}/app').createSync();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async {
        final args = _args(call);
        final key = args['key'] as String?;
        switch (call.method) {
          case 'read':
            return _vault[key];
          case 'write':
            _vault[key!] = args['value']! as String;
          case 'delete':
            _vault.remove(key);
          case 'deleteAll':
            _vault.clear();
          case 'readAll':
            return Map.of(_vault);
          case 'containsKey':
            return _vault.containsKey(key);
        }
        return null;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '${_files.path}/app',
    );
    messenger.setMockMethodCallHandler(const MethodChannel('kibuo/folder'), (
      call,
    ) async {
      switch (call.method) {
        case 'reachable':
          return true;
        case 'write':
          // The backup reaches the folder, and the new phone.
          final args = _args(call);
          final name = args['name']! as String;
          File(args['path']! as String).copySync('${_files.path}/$name');
          _sent = (path: '${_files.path}/$name', name: name);
          return true;
        case 'list':
          return <String>[];
      }
      return null;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('kibuo/backup-file'),
      (call) async => switch (call.method) {
        'pick' => switch (_sent) {
          final sent? => {'path': sent.path, 'name': sent.name},
          null => null,
        },
        _ => null,
      },
    );
  }

  final _files = Directory.systemTemp.createTempSync('kibuo-aide-');
  final _vault = <String, String>{
    'backup_folder_uri':
        'content://com.android.externalstorage.documents/tree/'
        'primary%3ADownload%2FKibuo',
    'backup_folder_name': 'Download/Kibuo',
  };
  ({String path, String name})? _sent;

  static Map<String, Object?> _args(MethodCall call) =>
      switch (call.arguments) {
        final Map<Object?, Object?> map => map.cast<String, Object?>(),
        _ => const {},
      };

  /// kibuo installed on a new phone: nothing in its vault.
  void newPhone() => _vault.clear();

  void forget() => _files.deleteSync(recursive: true);
}
