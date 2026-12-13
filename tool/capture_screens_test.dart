// Draws the built screens at 390 × 844, with the real fonts, to compare them
// with the validated mock-ups of the design canvas. Not part of the checks.
//
//   flutter test --update-goldens tool/capture_screens_test.dart
//
// Images land in tool/screens_out/ (ignored by git). With KIBUO_NUIT=1, the
// screens are drawn in « Nuit », as nuit-<name>.png. KIBUO_LARGEUR=360 draws
// them on a narrower phone, KIBUO_TEXTE=1.15 with the phone's text that much
// larger (kibuo stops at 115 %), as <name>-360-115.png; KIBUO_COUPES=1 lists
// the texts cut on each screen (DIRECTION, « Quand ça ne tient pas »).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/attachment_repository.dart';
import 'package:kibuo/data/backup_file.dart';
import 'package:kibuo/data/backup_service.dart';
import 'package:kibuo/data/budget_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/debt_repository.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/data/key_vault.dart';
import 'package:kibuo/data/open_database.dart';
import 'package:kibuo/data/preference_store.dart';
import 'package:kibuo/data/project_repository.dart';
import 'package:kibuo/data/recurring_repository.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/budgets/budget_status.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/recurrences/schedule.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/l10n/app_localizations_fr.dart';
import 'package:kibuo/ui/accounts/accounts_screen.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/backup/backup_files.dart';
import 'package:kibuo/ui/backup/backup_folders.dart';
import 'package:kibuo/ui/backup/backup_screen.dart';
import 'package:kibuo/ui/backup/backup_sheet.dart';
import 'package:kibuo/ui/backup/password_sheet.dart';
import 'package:kibuo/ui/backup/restore_sheet.dart';
import 'package:kibuo/ui/backup/start_restore_sheet.dart';
import 'package:kibuo/ui/budgets/budget_book.dart';
import 'package:kibuo/ui/budgets/budgets_screen.dart';
import 'package:kibuo/ui/categories/categories_screen.dart';
import 'package:kibuo/ui/home/home_screen.dart';
import 'package:kibuo/ui/kit/design_system_screen.dart';
import 'package:kibuo/ui/lock/create_pin_screen.dart';
import 'package:kibuo/ui/lock/lock_controller.dart';
import 'package:kibuo/ui/lock/recovery_screens.dart';
import 'package:kibuo/ui/lock/unlock_screen.dart';
import 'package:kibuo/ui/month_start.dart';
import 'package:kibuo/ui/overview/categories_card.dart';
import 'package:kibuo/ui/overview/overview_screen.dart';
import 'package:kibuo/ui/projects/new_project_screen.dart';
import 'package:kibuo/ui/projects/project_screen.dart';
import 'package:kibuo/ui/settings/currency_screens.dart';
import 'package:kibuo/ui/settings/security_screens.dart';
import 'package:kibuo/ui/shell/app_shell.dart';
import 'package:kibuo/ui/start/data_gate.dart';
import 'package:kibuo/ui/start/first_launch.dart';
import 'package:kibuo/ui/start/start_screen.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';
import 'package:kibuo/ui/transactions/operation_screens.dart';
import 'package:kibuo/ui/transactions/operations_list.dart';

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

class _Recovery implements Recovery {
  @override
  Future<DateTime?> createdAt() async => DateTime(2026, 11, 15);
  @override
  Future<String> createCode() async => 'KB7Q4M2X9TPAH3WD';
  @override
  Future<bool> check(String typed) async => false;
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File(f).readAsBytes().then((b) => ByteData.view(b.buffer)),
      );
    }
    await loader.load();
  }

  await load('Inter', ['assets/fonts/Inter.ttf']);
  await load('PlusJakartaSans', ['assets/fonts/PlusJakartaSans.ttf']);
  await load('SpaceGrotesk', ['assets/fonts/SpaceGrotesk.ttf']);
  await load('PhosphorRegular', ['assets/icons/Phosphor.ttf']);
  await load('PhosphorBold', ['assets/icons/Phosphor-Bold.ttf']);
  await load('PhosphorFill', ['assets/icons/Phosphor-Fill.ttf']);
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent;
  await load('MaterialIcons', [
    '${sdk.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

/// The screens in « Nuit » rather than in the light palette.
final _night = Platform.environment['KIBUO_NUIT'] == '1';

/// The phone's width, 390 like the canvas unless told.
final _width = double.parse(Platform.environment['KIBUO_LARGEUR'] ?? '390');

/// The phone's text size: 1, or up to kibuo's 1.15.
final _text = double.parse(Platform.environment['KIBUO_TEXTE'] ?? '1');

/// « -360-115 » after a name drawn otherwise than at 390 and 100 %.
final _size = _width == 390 && _text == 1
    ? ''
    : '-${_width.round()}-${(_text * 100).round()}';

/// Lists the texts cut on each screen.
final _cuts = Platform.environment['KIBUO_COUPES'] == '1';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(_loadFonts);

  Future<void> show(WidgetTester tester, Widget home) async {
    KibuoColors.current = _night ? KibuoPalette.night : KibuoPalette.day;
    tester.view.physicalSize = Size(_width * 2, 1688);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = _text;
    // The phone's status bar and gesture bar (24 each), as on the device,
    // so a button too close to the edge shows in the capture.
    tester.view.padding = const FakeViewPadding(top: 48, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 48);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('kibuo/device'),
      (call) async => 'US',
    );
    // A new key per screen, so no sheet or route is left over from the last.
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: KibuoTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
        home: home,
        builder: (context, child) => Stack(
          children: [
            child!,
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 24,
              child: IgnorePointer(
                child: Center(
                  child: SizedBox(
                    width: 108,
                    height: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0x660E1320),
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The green caret blinks forever: past a field, wait instead of settling.
  Future<void> snap(
    WidgetTester tester,
    String name, {
    bool settle = true,
  }) async {
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 400));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens_out/${_night ? 'nuit-' : ''}$name$_size.png'),
    );
    if (_cuts) _printCuts(tester, name);
  }

  Future<LockController> lock({bool pin = true}) async {
    final c = LockController(
      vault: _Vault(),
      biometrics: _Bio(),
      privacy: _Privacy(),
      recovery: _Recovery(),
    );
    if (pin) await c.pins.setPin('2468');
    await c.load();
    await c.updateSettings(c.settings.copyWith(fingerprint: true));
    return c;
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
  }

  testWidgets('Design system', (tester) async {
    await show(tester, const DesignSystemScreen());
    await snap(tester, 'DesignSystem1');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2400));
    await snap(tester, 'DesignSystem2', settle: false);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1400));
    await snap(tester, 'DesignSystem3', settle: false);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1200));
    await snap(tester, 'DesignSystem4', settle: false);
  });

  testWidgets('Devises, then the rate sheet', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    addTearDown(db.close);
    var now = DateTime.utc(2026, 11, 3, 9);
    final repo = CurrencyRepository(db, now: () => now);
    await repo.ensurePrimaryCurrency('US');
    await repo.addCurrency('CDF');
    await repo.setRate('USD', 'CDF', RateValue.parse('2800'));
    await repo.addCurrency('EUR');
    await repo.setRate('USD', 'EUR', RateValue.parse('0.92'));
    now = DateTime.utc(2026, 11, 15, 9);
    await show(tester, CurrenciesScreen(repository: repo));
    await snap(tester, 'Devises');

    await tester.tap(find.text('Franc congolais, CDF'));
    await tester.pumpAndSettle();
    await type(tester, '2850');
    await snap(tester, 'TauxReglages');
  });

  testWidgets('Currency picker', (tester) async {
    await show(
      tester,
      const CurrencyPickerScreen(
        title: 'Votre devise principale',
        help:
            'Elle sert au suivi et aux rapports. Chaque compte gardera sa '
            'propre devise.',
        country: 'CD',
      ),
    );
    await snap(tester, 'Lancement2');
  });

  testWidgets('Security screens', (tester) async {
    final c = await lock();
    await show(tester, LockSettingsScreen(lock: c));
    await snap(tester, 'DelaiB');
    await tester.tap(find.text('Verrouiller après'));
    await snap(tester, 'DelaiB-feuille');
    await show(tester, PrivacyScreen(lock: c));
    await snap(tester, 'SecuConfid');
    await show(tester, RecoverySettingsScreen(lock: c));
    await snap(tester, 'RecupReglage');
  });

  testWidgets('Code screens', (tester) async {
    final c = await lock();
    await show(
      tester,
      KibuoLock(
        controller: c,
        eraseAll: () async {},
        child: UnlockScreen(controller: c, onUnlocked: () {}),
      ),
    );
    await type(tester, '2');
    await snap(tester, 'VerrouC2');
    await tester.tap(find.text(AppLocalizationsFr().lockForgot));
    await snap(tester, 'CodeOublie');

    final fresh = await lock(pin: false);
    await show(tester, CreatePinScreen(controller: fresh));
    await type(tester, '1357');
    await snap(tester, 'PinCreaC2');
    await show(tester, FingerprintOfferScreen(controller: fresh));
    await snap(tester, 'PinEmpreinte');
  });

  testWidgets('Recovery screens', (tester) async {
    await show(tester, const RecoveryShowScreen(code: 'KB7Q4M2X9TPAH3WD'));
    await snap(tester, 'CodeRecup');
    await show(
      tester,
      const RecoveryProofScreen(code: 'KB7Q4M2X9TPAH3WD', group: 3),
    );
    await tester.enterText(find.byType(TextField), '9TP');
    await snap(tester, 'RecupPreuve');
    await show(tester, RecoveryEntryScreen(onCode: (_) async => false));
    await tester.enterText(find.byType(TextField).first, 'KB7Q4M2X9TPAH3W');
    await snap(tester, 'RecupSaisie');
    await show(tester, UnreadableScreen(onStartOver: () {}, onRecover: () {}));
    await snap(tester, 'RecupIllisible');
  });

  testWidgets('Comptes', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    addTearDown(db.close);
    final currencies = CurrencyRepository(
      db,
      now: () => DateTime.utc(2026, 11, 3),
    );
    await currencies.ensurePrimaryCurrency('US');
    await currencies.addCurrency('CDF');
    await currencies.setRate('USD', 'CDF', RateValue.parse('2800'));
    final accounts = AccountRepository(db);
    final day = DateTime.utc(2026, 11, 3);
    for (final (name, type, money) in [
      ('M-Pesa dollars', AccountType.mobile, const Money(20000, 'USD')),
      ('Airtel Money', AccountType.mobile, const Money(8400000, 'CDF')),
      ('Rawbank', AccountType.bank, const Money(93000, 'USD')),
      ('Poche', AccountType.cash, const Money(1850, 'USD')),
    ]) {
      await accounts.create(
        name: name,
        type: type,
        opening: money,
        openingDate: day,
      );
    }
    await show(
      tester,
      AccountsScreen(accounts: accounts, currencies: currencies),
    );
    await snap(tester, 'Comptes');
    await tester.tap(find.text('Rawbank'));
    await snap(tester, 'CompteModif');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Solde de départ'));
    await tester.pump();
    for (final d in '120'.split('')) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    await snap(tester, 'CompteNouveau', settle: false);
  });

  testWidgets('Catégories', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    addTearDown(db.close);
    final repo = CategoryRepository(db);
    await show(tester, CategoriesScreen(categories: repo));
    await tester.tap(find.bySemanticsLabel('Transport · 5 sous-catégories'));
    await snap(tester, 'Categories');
    await tester.tap(find.text('Ajouter une sous-catégorie'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Train');
    await snap(tester, 'CatNouvelle');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repas'));
    await snap(tester, 'CatModif');
  });

  // The order of the categories (canvas OrdreA1 to OrdreAstuce): a line
  // held is drawn while the finger is still down.
  testWidgets('Ordre des catégories', (tester) async {
    // The lifted line's shadow is what shows it lifted: drawn as on the
    // phone, not as the flat block tests draw by default.
    debugDisableShadows = false;
    late KibuoDatabase db;
    Future<CategoryRepository> fresh() async {
      db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
      addTearDown(db.close);
      return CategoryRepository(db);
    }

    Future<TestGesture> hold(String name, double dy) async {
      final finger = await tester.startGesture(
        tester.getCenter(find.text(name)),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(Offset(0, dy / 8));
        await tester.pump(const Duration(milliseconds: 16));
      }
      return finger;
    }

    await show(tester, CategoriesScreen(categories: await fresh()));
    var finger = await hold(
      'Courses',
      tester.getCenter(find.text('Repas')).dy -
          tester.getCenter(find.text('Courses')).dy +
          36,
    );
    await snap(tester, 'OrdreA1', settle: false);
    await finger.up();
    await tester.pumpAndSettle();

    await show(tester, CategoriesScreen(categories: await fresh()));
    await tester.tap(find.bySemanticsLabel('Repas · 2 sous-catégories'));
    await tester.pumpAndSettle();
    finger = await hold(
      'Marché',
      tester.getCenter(find.text('Courses')).dy -
          tester.getCenter(find.text('Marché')).dy,
    );
    await snap(tester, 'OrdreA2', settle: false);
    await finger.up();
    await tester.pump(const Duration(milliseconds: 100));
    await snap(tester, 'OrdreA3', settle: false);
    await tester.pump(const Duration(seconds: 7));

    await show(tester, CategoriesScreen(categories: await fresh()));
    await tester.tap(find.bySemanticsLabel('Repas · 2 sous-catégories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marché'));
    await snap(tester, 'OrdreDans');
    await tester.tap(find.text('Repas').last);
    await snap(tester, 'OrdreDansFeuille');

    // Still, as for those who ask the phone for less motion.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final repo = await fresh();
    await show(
      tester,
      CategoriesScreen(categories: repo, hints: HintStore(db)),
    );
    await snap(tester, 'OrdreAstuce');
    debugDisableShadows = true;
  });

  testWidgets('Saisie', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    addTearDown(db.close);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
    );
    await data.currencies.ensurePrimaryCurrency('US');
    await data.currencies.addCurrency('CDF');
    await data.currencies.setRate('USD', 'CDF', RateValue.parse('2800'));
    final mpesa = await data.accounts.create(
      name: 'M-Pesa',
      type: AccountType.mobile,
      opening: const Money(20000, 'USD'),
      openingDate: DateTime.utc(2026, 11, 1),
    );
    final id = await data.transactions.create(
      kind: EntryKind.expense,
      accountId: mpesa,
      categoryId: 'default-taxi',
      paid: const Money(1400000, 'CDF'),
      rate: ExchangeRate(
        base: 'USD',
        quote: 'CDF',
        value: RateValue.parse('2850'),
      ),
      rateTyped: true,
      fees: 20,
      date: DateTime.now().subtract(const Duration(minutes: 5)),
      note: 'Vers le marché de Gambela avec maman pour les courses.',
    );
    await data.transactions.create(
      kind: EntryKind.income,
      accountId: mpesa,
      categoryId: 'default-salary',
      paid: const Money(90000, 'USD'),
      fees: 0,
      date: DateTime.now().subtract(const Duration(days: 1)),
    );
    await show(
      tester,
      Scaffold(
        body: SafeArea(child: OperationsScreen(data: data)),
      ),
    );
    await snap(tester, 'Operations');
    for (final (name, kind) in [
      ('Reçu taxi.pdf', AttachmentKind.pdf),
      ('Facture.docx', AttachmentKind.file),
    ]) {
      await tester.runAsync(
        () => data.attachments.add(
          transactionId: id,
          bytes: Uint8List(27000),
          name: name,
          kind: kind,
        ),
      );
    }
    await show(tester, OperationDetailScreen(data: data, id: id));
    await snap(tester, 'OperationDetail');
    await tester.scrollUntilVisible(find.text('Facture.docx'), 200);
    await snap(tester, 'OperationDetailAttachments');
    await tester.tap(find.text('Reçu taxi.pdf'));
    await tester.pumpAndSettle();
    await snap(tester, 'AttachmentViewer');
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Supprimer l’opération'), 200);
    await tester.tap(find.text('Supprimer l’opération'));
    await tester.pumpAndSettle();
    await snap(tester, 'DeleteSheet');
    await show(
      tester,
      EntryScreen(
        data: data,
        kind: EntryKind.expense,
        initial: await data.transactions.get(id),
        editing: true,
      ),
    );
    await tester.tap(find.text('Retiré du compte'));
    await snap(tester, 'SaisieDecompte', settle: false);
    await show(tester, EntryScreen(data: data, kind: EntryKind.expense));
    await tester.tap(find.text('7').last);
    await snap(tester, 'SaisieNouvelle', settle: false);
  });

  testWidgets('Démarrage, image par image', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: KibuoTheme.light(),
        home: const StartScreen(),
      ),
    );
    await tester.pump();
    var at = 0;
    for (final ms in [300, 480, 620, 1000]) {
      await tester.pump(Duration(milliseconds: ms - at));
      at = ms;
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screens_out/demarrage_$ms.png'),
      );
    }
  });

  testWidgets('Accueil et Plus, dans toute l\'app', (tester) async {
    // The whole app, with its tabs, as the emulator's data: what a larger
    // text or a narrower phone cuts (KIBUO_LARGEUR, KIBUO_TEXTE).
    for (final name in [
      'plugins.it_nomads.com/flutter_secure_storage',
      'kibuo/privacy',
      'kibuo/folder',
      'kibuo/backup-file',
      'kibuo/auto-backup',
      'dexterous.com/flutter/local_notifications',
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => call.method == 'readAll' ? <String, String>{} : null,
      );
    }
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'tout');
    addTearDown(db.close);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      debts: DebtRepository(db),
      projects: ProjectRepository(db),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime daysAgo(int n) => today.subtract(Duration(days: n));
    await tester.runAsync(() async {
      await data.currencies.ensurePrimaryCurrency('CD');
      final cca = await data.accounts.create(
        name: 'CCa',
        type: AccountType.mobile,
        opening: const Money(8400000, 'CDF'),
        openingDate: DateTime.utc(2026, 11, 1),
      );
      final trip = await data.projects!.create(
        name: 'Voyage',
        icon: 'airplane',
        accountId: cca,
        goal: 3000000,
        startedOn: DateTime(2026, 11, 1),
      );
      await data.projects!.putAside(trip, amount: 1000000, date: today);
      // « À venir »: Internet, each month, from a day still to come.
      await RecurringRepository(db).create(
        kind: EntryKind.expense,
        accountId: cca,
        categoryId: 'default-internet',
        amount: const Money(1000000, 'CDF'),
        unit: RepeatUnit.month,
        start: today.add(const Duration(days: 13)),
      );
      for (final (direction, person, minor, late) in [
        (DebtDirection.owe, 'Patrick', 4000000, 8),
        (DebtDirection.owed, 'Grace', 100000, 13),
      ]) {
        await data.debts!.create(
          direction: direction,
          person: person,
          amount: Money(minor, 'CDF'),
          openedOn: DateTime(2026, 11, 1),
          due: daysAgo(late),
        );
      }
    });
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pumpAndSettle();
      }
    }

    await show(tester, KibuoData(database: db, child: const AppShell()));
    await settle();
    await snap(tester, 'Accueil_tout');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle();
    await snap(tester, 'Accueil_tout_bas');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle();
    await snap(tester, 'Accueil_tout_venir');
    // The + sheet, then closed.
    await tester.tap(find.bySemanticsLabel(RegExp('Ajouter une opération')));
    await settle();
    await snap(tester, 'Ajouter_tout');
    await tester.tap(find.byTooltip('Fermer'));
    await settle();
    await tester.tap(find.text('Opérations').last);
    // Its first visit shows the swipe tip, which loops: no settling.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.tap(find.text('Compris'));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    await snap(tester, 'Operations_tout', settle: false);
    await tester.tap(find.text('Plus').last);
    await settle();
    await snap(tester, 'Plus_tout');
    // Each space and setting opened from Plus, then back.
    for (final (row, name) in [
      ('Comptes', 'Plus_comptes'),
      ('Budgets', 'Plus_budgets'),
      ('Projets', 'Plus_projets'),
      ('Dettes et créances', 'Plus_dettes'),
      ('Récurrences', 'Plus_recurrences'),
      ('Réglages', 'Plus_reglages'),
      ('Sauvegarde et export', 'Plus_sauvegarde'),
    ]) {
      await tester.scrollUntilVisible(
        find.text(row).last,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(row).last);
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      await snap(tester, name, settle: false);
      // kibuo's own ‹: the app's navigator goes back.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    // A third debt, of seven figures, and a long name.
    await tester.runAsync(
      () => data.debts!.create(
        direction: DebtDirection.owed,
        person: 'Jean-Pierre Kabongo',
        amount: const Money(125000000, 'CDF'),
        openedOn: DateTime(2026, 11, 1),
        due: daysAgo(3),
      ),
    );
    await tester.tap(find.text('Accueil').last);
    await settle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await settle();
    await snap(tester, 'Accueil_grand');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle();
    await snap(tester, 'Accueil_grand_bas');
    // Nothing owed any more: Je dois empty, « Rien » and its « — ».
    final patrick = (await tester.runAsync(data.debts!.debts))!
        .firstWhere((d) => d.person == 'Patrick');
    await tester.runAsync(() => data.debts!.delete(patrick.id));
    await tester.tap(find.text('Plus').last);
    await settle();
    await tester.tap(find.text('Accueil').last);
    await settle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await settle();
    await snap(tester, 'Accueil_vide');
  });

  testWidgets('Accueil, Disponible sous zéro et à zéro', (tester) async {
    // DIRECTION, boards Total_negatif and Total_zero (29 November 2026).
    for (final (name, opening) in [
      ('Accueil_negatif', -51000),
      ('Accueil_zero', 0),
    ]) {
      final db = KibuoDatabase(NativeDatabase.memory(), deviceId: name);
      final data = EntryData(
        accounts: AccountRepository(db),
        categories: CategoryRepository(db),
        currencies: CurrencyRepository(db),
        transactions: TransactionRepository(db),
        attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
        debts: DebtRepository(db),
        projects: ProjectRepository(db),
      );
      await data.currencies.ensurePrimaryCurrency('US');
      await data.accounts.create(
        name: 'Poche',
        type: AccountType.cash,
        opening: Money(opening, 'USD'),
        openingDate: DateTime.utc(2026, 11, 1),
      );
      await show(
        tester,
        HomeScreen(data: data, onOpenProjects: () {}, onNewProject: () {}),
      );
      await snap(tester, name);
      await db.close();
    }
  });

  testWidgets('Aperçu', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'ap');
    addTearDown(db.close);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      debts: DebtRepository(db),
      projects: ProjectRepository(db),
    );
    await data.currencies.ensurePrimaryCurrency('US');
    final mpesa = await data.accounts.create(
      name: 'M-Pesa',
      type: AccountType.mobile,
      opening: const Money(500000, 'USD'),
      openingDate: DateTime.utc(2025, 12),
    );
    // The canvas ApercuP2 is drawn on 12 November 2026 at 15 h.
    final now = DateTime(2026, 11, 12, 15, 20);
    var seed = 7;
    int next(int max) =>
        (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % max;
    await db.transaction(() async {
      for (
        var d = DateTime(2025, 12);
        d.isBefore(now);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        for (var k = 0; k < 1 + next(3); k++) {
          final at = DateTime(d.year, d.month, d.day, 7 + next(15), next(60));
          if (at.isAfter(now)) continue;
          await data.transactions.create(
            kind: EntryKind.expense,
            accountId: mpesa,
            categoryId: 'default-taxi',
            paid: Money(300 + next(2500), 'USD'),
            fees: 0,
            date: at,
          );
        }
        if (d.day == 1 || next(9) == 0) {
          await data.transactions.create(
            kind: EntryKind.income,
            accountId: mpesa,
            categoryId: 'default-salary',
            paid: Money(d.day == 1 ? 100000 : 3000 + next(9000), 'USD'),
            fees: 0,
            date: DateTime(d.year, d.month, d.day, 9),
          );
        }
      }
    });
    final taxi = await data.categories.category('default-taxi');
    await BudgetRepository(db).create(
      categoryId: taxi!.parentId ?? taxi.id,
      amount: const Money(45000, 'USD'),
      fromMonth: 202601,
    );
    await data.debts!.create(
      direction: DebtDirection.owe,
      person: 'Patrick',
      amount: const Money(17500, 'USD'),
      openedOn: DateTime(2026, 10),
      due: DateTime(2026, 11, 10),
      accountId: mpesa,
    );
    await data.debts!.create(
      direction: DebtDirection.owed,
      person: 'Grace',
      amount: const Money(9500, 'USD'),
      openedOn: DateTime(2026, 10, 15),
      due: DateTime(2026, 11, 20),
      accountId: mpesa,
    );
    final trip = await data.projects!.create(
      name: 'Voyage',
      icon: 'airplane',
      accountId: mpesa,
      goal: 50000,
      startedOn: DateTime(2026, 9),
      due: DateTime(2027, 3),
    );
    await data.projects!.putAside(
      trip,
      amount: 30000,
      date: DateTime(2026, 11, 5),
    );
    Future<void> open() => show(
      tester,
      Scaffold(
        body: SafeArea(
          child: OverviewScreen(
            data: data,
            clock: () => now,
            budgets: BudgetLoader(data, BudgetRepository(db)),
          ),
        ),
      ),
    );
    Future<void> tiles(String name) async {
      await tester.scrollUntilVisible(find.text('Suivre'), 300);
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      await snap(tester, name);
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
    }

    Future<void> choose(List<String> taps) async {
      await tester.tap(find.byIcon(KibuoIcons.caretDown).first);
      await tester.pumpAndSettle();
      for (final t in taps) {
        await tester.ensureVisible(find.text(t).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(t).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Voir'));
      await tester.pumpAndSettle();
    }

    await open();
    await snap(tester, 'Apercu_mois');
    await tiles('Apercu_tuiles_mois');
    await tester.scrollUntilVisible(find.text('Suivre'), 300);
    await tester.tap(find.text('Suivre'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_suivre');
    for (final t in [
      'Épargne',
      'Moyenne',
      'Jour ou mois le plus cher',
      'À venir',
      'Patrimoine net',
    ]) {
      await tester.scrollUntilVisible(
        find.text(t).last,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(t).last);
      await tester.pumpAndSettle();
    }
    await snap(tester, 'Apercu_suivre_tout');
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Voir les'), 300);
    // Clear of the bottom bar, whatever the grid's columns.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Voir les'));
    await tester.pumpAndSettle();
    await tiles('Apercu_tuiles_mois_toutes');
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_tuiles_mois_bas');
    await tester.ensureVisible(find.text('Dépensé').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dépensé').first);
    await tester.pumpAndSettle();
    for (var i = 1; i <= 13; i++) {
      await snap(tester, 'Apercu_grand_${i.toString().padLeft(2, '0')}');
      if (i < 13) {
        await tester.drag(find.byType(PageView), const Offset(-330, 0));
        await tester.pumpAndSettle();
      }
    }
    await tester.tapAt(const Offset(20, 820));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(KibuoIcons.caretDown).first);
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_feuille');
    await tester.tap(find.text('Voir'));
    await tester.pumpAndSettle();
    await choose(['Bâtonnets']);
    await snap(tester, 'Apercu_batonnets');
    await tester.tap(find.text('Entrées'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_entrees');
    await tester.tap(find.text('Sorties'));
    await choose(['Courbe', 'Semaine']);
    await snap(tester, 'Apercu_semaines');
    await choose(['1 an']);
    await snap(tester, 'Apercu_an');
    await tiles('Apercu_an_tuiles');
    await choose(['Semaine']);
    await snap(tester, 'Apercu_an_semaines');
    await choose(['7 jours']);
    await snap(tester, 'Apercu_7jours');
    await tiles('Apercu_7jours_tuiles');
    await choose(['Aujourd’hui']);
    await snap(tester, 'Apercu_jour');
    await tiles('Apercu_jour_tuiles');
    await choose(['24 h']);
    await snap(tester, 'Apercu_24h');
    await tester.tap(find.byIcon(KibuoIcons.caretLeft));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_24h_avant');
    await tester.tap(find.byIcon(KibuoIcons.caretDown).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Personnalisée'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personnalisée'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_perso_feuille');
    await tester.tap(find.text('Voir'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_perso');
    await tiles('Apercu_perso_tuiles');
    await tester.tap(find.byIcon(KibuoIcons.caretLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(KibuoIcons.caretLeft));
    await tester.pumpAndSettle();
    await choose(['1 mois']);
    await tester.tap(find.byIcon(KibuoIcons.caretLeft));
    await tester.pumpAndSettle();
    await choose(['D’après']);
    await snap(tester, 'Apercu_octobre_apres');
    await tester.tap(find.text('Catégories'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_categories');
    final rest = find.textContaining('autres catégories');
    if (rest.evaluate().isNotEmpty) {
      await tester.ensureVisible(rest);
      await tester.pumpAndSettle();
      await tester.tap(rest);
      await tester.pumpAndSettle();
      await snap(tester, 'Apercu_categories_autres');
    }
    await tester.tap(
      find
          .descendant(
            of: find.byType(CategoriesCard),
            matching: find.byType(InkWell),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_categorie_page');
    await tester.tap(find.byIcon(KibuoIcons.caretLeft).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrées'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_categories_entrees');
    await tester.tap(find.text('Patrimoine'));
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_patrimoine');
    await choose(['1 mois']);
    await tester.tap(find.byIcon(KibuoIcons.caretRight).first);
    await tester.pumpAndSettle();
    await snap(tester, 'Apercu_patrimoine_courant');
  });

  testWidgets('Premier lancement', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'cap');
    addTearDown(db.close);
    await CurrencyRepository(db).ensurePrimaryCurrency('US');
    await show(
      tester,
      KibuoData(
        database: db,
        child: const FirstLaunchGate(child: Text('Accueil')),
      ),
    );
    await snap(tester, 'lancement_1');
    await tester.tap(find.text('Continuer'));
    await snap(tester, 'lancement_2');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'M-Pesa');
    FocusManager.instance.primaryFocus?.unfocus();
    await snap(tester, 'lancement_3');
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await snap(tester, 'lancement_3_decouvert');
    await tester.tap(find.text('Continuer'));
    await snap(tester, 'lancement_4');
  });

  // The sheets not seen at 115 % on 4 December 2026: projects, budgets with
  // their numbers, backup (DIRECTION, « Quand ça ne tient pas »). Long
  // names and seven-figure amounts, the worst the screens meet.

  /// Database work happens outside the test's fake time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Fermer').last);
    await settle(tester);
  }

  testWidgets('Projets, ses feuilles', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'projets');
    addTearDown(db.close);
    final projects = ProjectRepository(db);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      projects: projects,
    );
    final now = DateTime(2026, 12, 12, 10);
    final id = (await tester.runAsync(() async {
      await data.currencies.ensurePrimaryCurrency('CD');
      final cca = await data.accounts.create(
        name: 'CCa',
        type: AccountType.mobile,
        opening: const Money(48400000, 'CDF'),
        openingDate: DateTime.utc(2026, 11, 1),
      );
      await data.accounts.create(
        name: 'Rawbank Épargne',
        type: AccountType.bank,
        opening: const Money(150000000, 'CDF'),
        openingDate: DateTime.utc(2026, 11, 1),
      );
      final id = await projects.create(
        name: 'Rentrée scolaire des enfants',
        icon: 'airplane',
        accountId: cca,
        goal: 125000000,
        startedOn: DateTime(2026, 11, 1),
        due: DateTime(2027, 9, 1),
      );
      await projects.putAside(id, amount: 4150000, date: DateTime(2026, 11, 2));
      return id;
    }))!;
    await show(
      tester,
      ProjectScreen(data: data, projects: projects, id: id, now: () => now),
    );
    await settle(tester);
    await snap(tester, 'Projet_fiche');
    await tester.tap(find.text('Mettre de côté'));
    await settle(tester);
    await snap(tester, 'Projet_mettre');
    await tester.tap(find.text('Pris sur'));
    await settle(tester);
    await snap(tester, 'Projet_mettre_compte');
    await tester.tap(find.text('Rawbank Épargne').last);
    await settle(tester);
    await snap(tester, 'Projet_mettre_autre');
    await tester.tap(find.text('Mettre de côté').last);
    // « Mis de côté » closes by itself after a while: no settling.
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    await snap(tester, 'Projet_mis_de_cote', settle: false);
    await tester.tap(find.text('Annuler').last);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Reprendre de l’argent'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Reprendre de l’argent'));
    await settle(tester);
    await snap(tester, 'Projet_reprendre');
    await closeSheet(tester);
    // All that is missing: « Objectif atteint ».
    await tester.tap(find.text('Mettre de côté').last);
    await settle(tester);
    await tester.tap(find.text('Pris sur'));
    await settle(tester);
    await tester.tap(find.text('Rawbank Épargne').last);
    await settle(tester);
    await tester.tap(find.text('ce qui manque'));
    await settle(tester);
    await tester.tap(find.text('Mettre de côté').last);
    await settle(tester);
    await snap(tester, 'Projet_atteint');
  });

  testWidgets('Projets, nouveau et modifier', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'projet2');
    addTearDown(db.close);
    final projects = ProjectRepository(db);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      projects: projects,
    );
    final now = DateTime(2026, 12, 12, 10);
    final id = (await tester.runAsync(() async {
      await data.currencies.ensurePrimaryCurrency('CD');
      final cca = await data.accounts.create(
        name: 'CCa',
        type: AccountType.mobile,
        opening: const Money(48400000, 'CDF'),
        openingDate: DateTime.utc(2026, 11, 1),
      );
      final id = await projects.create(
        name: 'Rentrée scolaire des enfants',
        icon: 'airplane',
        accountId: cca,
        goal: 125000000,
        startedOn: DateTime(2026, 11, 1),
        due: DateTime(2027, 9, 1),
      );
      await projects.putAside(id, amount: 4150000, date: DateTime(2026, 11, 2));
      return id;
    }))!;
    await show(
      tester,
      NewProjectScreen(data: data, projects: projects, now: () => now),
    );
    await settle(tester);
    await snap(tester, 'Projet_nouveau');
    await show(
      tester,
      ProjectScreen(data: data, projects: projects, id: id, now: () => now),
    );
    await settle(tester);
    await tester.tap(find.text('Modifier'));
    await settle(tester);
    await snap(tester, 'Projet_modifier');
    await tester.scrollUntilVisible(
      find.text('Supprimer le projet'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Supprimer le projet'));
    await settle(tester);
    await snap(tester, 'Projet_supprimer');
  });

  testWidgets('Budgets, avec des budgets', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'budgets');
    addTearDown(db.close);
    final data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
    );
    final budgets = BudgetRepository(db);
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    await tester.runAsync(() async {
      await data.currencies.ensurePrimaryCurrency('CD');
      final cca = await data.accounts.create(
        name: 'CCa',
        type: AccountType.mobile,
        opening: const Money(148400000, 'CDF'),
        openingDate: DateTime.utc(today.year - 1),
      );
      await data.categories.categories(CategoryKind.out);
      final month = monthKey(periodOf(day).month);
      for (final (category, budget, spent) in [
        ('default-food', 45000000, 41250000),
        ('default-transport', 12000000, 13850000),
        ('default-outings', 25000000, 3000000),
        ('default-communication', 8000000, 0),
      ]) {
        await budgets.create(
          categoryId: category,
          amount: Money(budget, 'CDF'),
          fromMonth: month,
        );
        if (spent == 0) continue;
        await data.transactions.create(
          kind: EntryKind.expense,
          accountId: cca,
          categoryId: category,
          paid: Money(spent, 'CDF'),
          fees: 0,
          date: day,
        );
      }
    });
    await show(
      tester,
      BudgetsScreen(
        loader: BudgetLoader(data, budgets),
        prefs: PreferenceStore(db),
      ),
    );
    await settle(tester);
    await snap(tester, 'Budgets_donnees');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle(tester);
    await snap(tester, 'Budgets_donnees_bas');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1200));
    await settle(tester);
    await tester.tap(find.text('Transport').first);
    await settle(tester);
    await snap(tester, 'Budget_detail');
  });

  testWidgets('Sauvegarde, ses feuilles', (tester) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'sauve');
    addTearDown(db.close);
    final service = _BackupService(db);
    final folders = _BackupFolders();
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => runBackup(
                context,
                service,
                folders: folders,
                now: () => DateTime(2026, 12, 12, 21, 4),
                share: (file, {required type}) async => false,
              ),
              child: const Text('sauvegarder'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('sauvegarder'));
    await settle(tester);
    await snap(tester, 'Sauvegarde_feuille');
    await tester.tap(find.text('Sauvegarder').last);
    // « Sauvegarde faite » closes by itself after a while: no settling.
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    await snap(tester, 'Sauvegarde_faite', settle: false);
  });

  testWidgets('Sauvegarde, restaurer et mot de passe', (tester) async {
    final dir = Directory.systemTemp.createTempSync('kibuo_capture_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final vault = _Vault();
    final (db, file) = (await tester.runAsync(() async {
      final db = ((await openKibuoDatabase(
        folder: dir,
        vault: vault,
        inBackground: false,
      )) as Opened).database;
      for (final name in ['CCa', 'Rawbank Épargne', 'Poche']) {
        await AccountRepository(db).create(
          name: name,
          type: AccountType.mobile,
          opening: const Money(100000, 'USD'),
          openingDate: DateTime.utc(2026, 11, 1),
        );
      }
      final file = File('${dir.path}/kibuo-2026-11-03-2104.kibuo');
      await writeBackup(
        db,
        appFolder: dir,
        out: file,
        createdAt: DateTime(2026, 11, 3, 21, 4),
        rounds: 1000,
      );
      return (db, file);
    }))!;
    addTearDown(() => tester.runAsync(db.close));
    final service = BackupService(
      db: db,
      appFolder: () async => dir,
      vault: vault,
      rounds: 1000,
    );
    await tester.runAsync(
      () => service.setFolder(
        const BackupFolder(
          uri: 'content://tree/dl',
          name: 'Téléchargements/kibuo sauvegardes du téléphone',
        ),
      ),
    );
    final now = DateTime(2026, 12, 12, 17, 23);
    await show(
      tester,
      BackupScreen(
        service: service,
        now: () => now,
        folders: _BackupFolders(),
        files: _BackupFiles(
          PickedBackup(file: file, name: file.uri.pathSegments.last),
        ),
        restore: RestoreTools(
          service: service,
          transactions: TransactionRepository(db),
          folders: _BackupFolders(),
          now: () => now,
          replace: (contents) async {},
        ),
        schedule: ({required on}) async {},
      ),
    );
    await settle(tester);
    await snap(tester, 'Sauvegarde_ecran');
    await tester.tap(find.text('Choisir un fichier'));
    await settle(tester);
    await snap(tester, 'Restauration_feuille');
    await tester.tap(find.text('Remplacer'));
    await settle(tester);
    await settle(tester);
    await snap(tester, 'Restauration_faite');
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showBackupPasswordSheet(context, service),
              child: const Text('mot de passe'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mot de passe'));
    await settle(tester);
    await snap(tester, 'Sauvegarde_mot_de_passe', settle: false);
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => runStartRestore(
                context,
                PickedBackup(file: file, name: file.uri.pathSegments.last),
                replace: (contents) async {},
              ),
              child: const Text('j’ai une sauvegarde'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('j’ai une sauvegarde'));
    await settle(tester);
    await snap(tester, 'Restauration_depart');
  });
}

class _BackupFiles implements BackupFiles {
  _BackupFiles(this.picked);

  final PickedBackup picked;

  @override
  Future<PickedBackup?> pick() async => picked;

  @override
  Future<PickedBackup?> takeOpened() async => null;

  @override
  Listenable get opened => ValueNotifier(0);
}

/// The backup as kibuo would make it, without writing anything.
class _BackupService extends BackupService {
  _BackupService(KibuoDatabase db)
    : super(db: db, appFolder: () async => Directory.systemTemp);

  @override
  Future<BackupState> state() async => BackupState(
    folder: const BackupFolder(
      uri: 'content://tree/dl',
      name: 'Download/kibuo sauvegardes du téléphone',
    ),
    last: DateTime(2026, 12, 5, 20, 41),
    hasPassword: false,
  );

  @override
  Future<String?> rememberedPassword() async => null;

  @override
  Future<File> write({
    required DateTime now,
    String? password,
    String? language,
  }) async {
    // In a folder of its own, which kibuo removes after.
    final out = Directory.systemTemp.createTempSync('kibuo_out_');
    return File('${out.path}/kibuo-2026-12-12-2104.kibuo')
      ..writeAsStringSync('kibuo');
  }

  @override
  Future<void> done(DateTime at) async {}
}

class _BackupFolders implements BackupFolders {
  @override
  Future<BackupFolder?> pick() async => null;

  @override
  Future<bool> reachable(BackupFolder folder) async => true;

  @override
  Future<bool> write(BackupFolder folder, String name, File file) async => true;

  @override
  Future<List<String>> list(BackupFolder folder) async => const [];

  @override
  Future<void> delete(BackupFolder folder, String name) async {}
}

/// Prints every text drawn shorter than it is: cut by « … », or by the edge.
void _printCuts(WidgetTester tester, String name) {
  final cut = <String>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.attached) {
      final wide = o.getMaxIntrinsicWidth(double.infinity);
      if (o.didExceedMaxLines ||
          (o.maxLines == 1 && wide > o.size.width + .5)) {
        cut.add(o.text.toPlainText().replaceAll('\n', ' '));
      }
    }
    // Only what is on screen: a tab kept aside or offstage is skipped.
    if (o is RenderIndexedStack || o is RenderOffstage) {
      o.visitChildrenForSemantics(visit);
    } else {
      o.visitChildren(visit);
    }
  }

  visit(tester.binding.rootElement!.renderObject!);
  // ignore: avoid_print
  print('$name$_size: ${cut.isEmpty ? 'rien de coupé' : cut.join(' | ')}');
}
