// The help's images of « Répéter » in a new expense (« Comment répéter une
// opération chaque mois ? ») and of the sheet « Code oublié ? » on the lock
// screen (« J'ai oublié mon code : que faire ? »). See harness.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/key_vault.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/lock/lock_controller.dart';
import 'package:kibuo/ui/lock/unlock_screen.dart';
import 'package:kibuo/ui/shell/app_shell.dart';
import 'package:kibuo/ui/start/data_gate.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';

import 'harness.dart';

/// The phone's secure storage, in memory.
class _Vault implements KeyVault {
  final values = <String, String>{};
  @override
  Future<String?> read(String name) async => values[name];
  @override
  Future<void> write(String name, String value) async => values[name] = value;
  @override
  Future<void> delete(String name) async => values.remove(name);
  @override
  Future<void> deleteAll() async => values.clear();
}

/// A phone with a fingerprint, which never answers: the code stays asked.
class _Bio implements Biometrics {
  @override
  Future<bool> available() async => true;
  @override
  Future<bool> authenticate(String reason) async => false;
}

class _Privacy implements PrivacyPlatform {
  @override
  Future<bool> canHidePreview() async => true;
  @override
  Future<void> apply({
    required bool allowScreenshots,
    required bool hideInRecents,
    required bool androidCopy,
  }) async {}
}

/// A recovery code created on 15 November.
class _Recovery implements Recovery {
  @override
  Future<DateTime?> createdAt() async => DateTime(2026, 11, 15);
  @override
  Future<String> createCode() async => 'KB7Q4M2X9TPAH3WD';
  @override
  Future<bool> check(String typed) async => false;
}

void main() {
  setUpHelp('entry');

  testWidgets('The rent, repeated each month from its entry', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    // The + of the bottom bar, then « Dépense ».
    await tester.tap(find.bySemanticsLabel(l.plusButton));
    await wait(tester);
    await tester.tap(find.text(l.addExpense).last);
    await wait(tester);
    // 150 000 FC from M-Pesa, for the rent.
    await typeDigits(tester, '150000');
    await tester.tap(find.text(l.entryAccount));
    await wait(tester);
    await tester.tap(find.text('M-Pesa').last);
    await wait(tester);
    await tester.tap(find.text(l.entryCategory));
    await wait(tester);
    final rent = find.text(l.categoryName('rent')).last;
    await tester.ensureVisible(rent);
    await wait(tester, 4);
    await tester.tap(rent);
    await wait(tester);
    // The keypad put away: « Répéter » and « Enregistrer » in view.
    await tester.tap(find.text(l.keypadDone));
    await wait(tester);
    await snap(tester, 'entry-expense');
    final repeat = find.ancestor(
      of: find.text(l.repeatTitle),
      matching: find.byType(EntryField),
    );
    finger(tester, 'entryExpense.repeat', repeat, x: 260);

    // « Nouvelle récurrence », « Mois » already chosen.
    await tester.tap(repeat);
    await wait(tester);
    await snap(tester, 'repeat');
    // The button, not « Enregistrer » of « À chaque échéance ».
    final keep = find.widgetWithText(KibuoButton, l.repeatSave);
    finger(tester, 'repeat.save', keep, x: 290);

    await tester.tap(keep);
    await wait(tester);
    await snap(tester, 'entry-repeat');
    finger(
      tester,
      'entryRepeat.save',
      find.widgetWithText(KibuoButton, l.entrySave),
      x: 290,
    );
  });

  testWidgets('« Code oublié ? » on the lock screen', (tester) async {
    // Fingerprint on, and a recovery code: the sheet's three ways out.
    final lock = LockController(
      vault: _Vault(),
      biometrics: _Bio(),
      privacy: _Privacy(),
      recovery: _Recovery(),
    );
    await lock.pins.setPin('2468');
    await lock.load();
    await lock.updateSettings(lock.settings.copyWith(fingerprint: true));
    await showScreen(
      tester,
      KibuoLock(
        controller: lock,
        eraseAll: () async {},
        child: UnlockScreen(controller: lock, onUnlocked: () {}),
      ),
    );
    await tester.tap(find.text(l.lockForgot));
    await wait(tester);
    await snap(tester, 'lock-forgot');
  });
}
