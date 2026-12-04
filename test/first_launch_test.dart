import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/backup_service.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/first_launch_store.dart';
import 'package:kibuo/data/first_steps_store.dart';
import 'package:kibuo/data/key_vault.dart';
import 'package:kibuo/domain/accounts/account_total.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/start/first_steps.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/backup/backup_folders.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/fields.dart';
import 'package:kibuo/ui/lock/lock_controller.dart';
import 'package:kibuo/ui/start/data_gate.dart';
import 'package:kibuo/ui/start/first_launch.dart';
import 'package:kibuo/ui/start/start_entrance.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late _MemoryVault vault;
  late BackupService backups;
  late _Folders folders;
  final scheduled = <bool>[];
  setUp(() async {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    vault = _MemoryVault();
    backups = BackupService(
      db: db,
      appFolder: () async => Directory.systemTemp,
      vault: vault,
    );
    folders = _Folders();
    scheduled.clear();
    // As the app does when its data opens (main.dart).
    await CurrencyRepository(db).ensurePrimaryCurrency('US');
  });
  tearDown(() async {
    appLanguageChoice.value = null;
    await db.close();
  });

  Future<void> start(
    WidgetTester tester, {
    LockController? lock,
    Widget home = const Text('Accueil'),
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final app = ValueListenableBuilder<Locale?>(
      valueListenable: appLanguageChoice,
      builder: (context, language, _) => MaterialApp(
        locale: language,
        theme: KibuoTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
        home: KibuoData(
          database: db,
          child: FirstLaunchGate(
            backups: LaunchBackups(
              service: (_) => backups,
              folders: folders,
              schedule: ({required on}) async => scheduled.add(on),
            ),
            child: home,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      lock == null
          ? app
          : KibuoLock(controller: lock, eraseAll: () async {}, child: app),
    );
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester, [String label = 'Continuer']) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Lets the database answer what a touch asked of it, then settles.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> name(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField).first, name);
    await tester.pumpAndSettle();
  }

  testWidgets('a new app: language, currency, first account, then Accueil', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Bienvenue sur kibuo'), findsOneWidget);
    // Under « Continuer », at the first step only (PRODUCT: Restauration).
    expect(find.text('J’ai une sauvegarde'), findsOneWidget);

    await next(tester);
    expect(find.text('Étape 2 sur 4'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'congo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Franc congolais'));
    await tester.pumpAndSettle();
    await next(tester);
    expect(await CurrencyRepository(db).primaryCurrency(), 'CDF');

    expect(find.text('Étape 3 sur 4'), findsOneWidget);
    expect(find.text('Solde du'), findsNothing, reason: 'no balance date');
    final cont = find.widgetWithText(KibuoButton, 'Continuer');
    expect(tester.widget<KibuoButton>(cont).onPressed, isNull);
    await name(tester, 'M-Pesa');
    await next(tester);
    final accounts = await AccountRepository(db).accounts();
    expect(accounts.single.name, 'M-Pesa');
    expect(accounts.single.currency, 'CDF');
    expect(accounts.single.overdraft.allowed, isFalse);

    expect(find.text('Étape 4 sur 4'), findsOneWidget);
    expect(find.text('Verrouiller l’application'), findsOneWidget);
    expect(find.text('Sauvegardes automatiques'), findsOneWidget);
    expect(
      find.text('Chaque semaine, dans le dossier de votre choix.'),
      findsOneWidget,
    );
    await next(tester, 'Commencer');
    expect(find.text('Accueil'), findsOneWidget);
    expect(await FirstLaunchStore(db).needed(), isFalse);
    // « Pour bien démarrer » (PRODUCT, 2 December 2026): five steps, the
    // automatic backup left off.
    expect(await FirstStepsStore(db).steps(), FirstStep.values);
  });

  testWidgets('step 3: other accounts, each with its rate, all count in '
      'Disponible', (tester) async {
    await start(tester);
    await next(tester);
    await tester.enterText(find.byType(TextField), 'congo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Franc congolais'));
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('Étape 3 sur 4'), findsOneWidget);

    Future<void> keys(List<String> keys) async {
      for (final key in keys) {
        await tester.tap(find.text(key).last);
        await tester.pump();
      }
    }

    // The first account, as before: cash, 150 000 FC.
    await tester.tap(find.text('Espèces'));
    await name(tester, 'Poche');
    await tester.tap(find.byType(ValueField).first);
    await tester.pumpAndSettle();
    await keys(['1', '5', '0', '000']);
    await next(tester, 'Terminé');

    // Another one, in dollars, made in its own page with its rate.
    await tester.ensureVisible(find.text('Ajouter un autre compte'));
    await next(tester, 'Ajouter un autre compte');
    await name(tester, 'M-Pesa');
    await tester.tap(find.text('CDF'));
    await settle(tester);
    // Only the franc is ours yet: the dollar is in the whole list.
    await tester.tap(find.text('Autre devise…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'dollar am');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dollar américain'));
    await settle(tester);
    await tester.tap(find.byType(ValueField).first);
    await tester.pumpAndSettle();
    await keys(['1', '2', '0']);
    await next(tester, 'Terminé');
    expect(find.text('Taux du dollar américain'), findsOneWidget);
    await tester.ensureVisible(find.byType(ValueField).at(1));
    await tester.tap(find.byType(ValueField).at(1));
    await tester.pumpAndSettle();
    await keys(['2', '8', '5', '0']);
    await next(tester, 'Terminé');
    await next(tester, 'Ajouter le compte');

    // Back on step 3, made already: in « Autres comptes ».
    expect(find.text('Étape 3 sur 4'), findsOneWidget);
    expect(find.text('M-Pesa'), findsOneWidget);
    await next(tester);
    expect(find.text('Étape 4 sur 4'), findsOneWidget);

    final accounts = await AccountRepository(db).accounts();
    expect(
      {for (final a in accounts) a.name: a.currency},
      {'Poche': 'CDF', 'M-Pesa': 'USD'},
    );
    // The rate is the dollar's in Devises, as if typed there.
    final currencies = CurrencyRepository(db);
    final rate = await currencies.latestRate('CDF', 'USD');
    expect(rate!.rate.per('USD', 'CDF').toString(), '2850');
    // Accueil's « Disponible »: 150 000 FC and 120 $ at 2 850 FC.
    final cdf = await currencies.currency('CDF');
    final rates = {'USD': rate.rate};
    final available = totalIn(cdf, [
      for (final a in accounts) a.balance,
    ], (code) => rates[code]);
    expect(available.withoutRate, isEmpty);
    expect(available.amount, Money.fromMajor('492000', cdf));
  });

  group('step 4, left while the code was being made', () {
    late LockController lock;
    setUp(() async {
      lock = LockController(
        vault: _MemoryVault(),
        biometrics: _NoBiometrics(),
        privacy: _NoPrivacy(),
      );
      await lock.pins.setPin('2580');
      await lock.load();
      lock.unlock();
      await FirstLaunchStore(db).reached(4);
    });

    testWidgets('turned off, « Commencer » removes the code', (tester) async {
      await start(tester, lock: lock);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await next(tester, 'Commencer');
      expect(find.text('Accueil'), findsOneWidget);
      expect(lock.hasPin, isFalse);
    });
  });

  group('step 4, automatic backups (PRODUCT, 24 and 25 November)', () {
    setUp(() => FirstLaunchStore(db).reached(4));

    Switch backupSwitch(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch).last);

    testWidgets('a folder chosen: on, kept at « Commencer »', (tester) async {
      folders.toPick = const BackupFolder(
        uri: 'content://tree/dl',
        name: 'Download/Kibuo',
      );
      await start(tester);
      await tester.tap(find.text('Sauvegardes automatiques'));
      await tester.pumpAndSettle();
      expect(backupSwitch(tester).value, isTrue);
      // Variant 3 A: the card keeps its words.
      expect(
        find.text('Chaque semaine, dans le dossier de votre choix.'),
        findsOneWidget,
      );
      expect((await backups.state()).auto, isFalse, reason: 'not yet');
      await next(tester, 'Commencer');
      expect(find.text('Accueil'), findsOneWidget);
      final state = await backups.state();
      expect(state.auto, isTrue);
      expect(state.folder?.name, 'Download/Kibuo');
      expect(scheduled, [true]);
      // Turned on here: « Pour bien démarrer » has no backup step.
      expect(await FirstStepsStore(db).steps(), [
        FirstStep.expense,
        FirstStep.monthStart,
        FirstStep.debt,
        FirstStep.budget,
      ]);
    });
  });

  group('the end, at « Commencer » (PRODUCT, 4 December 2026)', () {
    setUp(() => FirstLaunchStore(db).reached(4));

    testWidgets('the first launch is over at once; Accueil comes in once the '
        'coin has fallen and it shows its figures, built only once', (
      tester,
    ) async {
      final figures = ValueNotifier(false);
      addTearDown(figures.dispose);
      _Home.built = 0;
      await start(tester, home: _Home(figures));

      await tester.tap(find.text('Commencer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      // The coin lifts. Left now, kibuo would open on Accueil.
      expect(await FirstLaunchStore(db).needed(), isFalse);
      expect(find.bySemanticsLabel('Accueil'), findsNothing);

      // In the piggy bank: Accueil gets ready under the logo, unseen.
      await tester.pump(const Duration(seconds: 2));
      expect(_Home.built, 1);
      expect(find.bySemanticsLabel('Accueil'), findsNothing);

      // Its figures there: the logo leaves, Accueil's blocks rise.
      figures.value = true;
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Accueil'), findsOneWidget);
      expect(_Home.built, 1);
    });
  });
}

/// Accueil as the app has it: it says once that it shows its figures, when
/// they come.
class _Home extends StatefulWidget {
  const _Home(this.figures);

  final ValueNotifier<bool> figures;

  static var built = 0;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void initState() {
    super.initState();
    _Home.built++;
    widget.figures.addListener(_shown);
  }

  void _shown() {
    if (widget.figures.value) StartEntrance.tellReady(context);
  }

  @override
  void dispose() {
    widget.figures.removeListener(_shown);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('Accueil');
}

class _MemoryVault implements KeyVault {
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

class _NoBiometrics implements Biometrics {
  @override
  Future<bool> available() async => false;

  @override
  Future<bool> authenticate(String reason) async => false;
}

class _NoPrivacy implements PrivacyPlatform {
  @override
  Future<bool> canHidePreview() async => true;

  @override
  Future<void> apply({
    required bool allowScreenshots,
    required bool hideInRecents,
    required bool androidCopy,
  }) async {}
}

class _Folders implements BackupFolders {
  BackupFolder? toPick;
  int asked = 0;

  @override
  Future<BackupFolder?> pick() async {
    asked++;
    return toPick;
  }

  @override
  Future<bool> reachable(BackupFolder folder) async => true;

  @override
  Future<bool> write(BackupFolder folder, String name, File file) async => true;

  @override
  Future<List<String>> list(BackupFolder folder) async => const [];

  @override
  Future<void> delete(BackupFolder folder, String name) async {}
}
