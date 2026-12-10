import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/l10n/app_localizations_fr.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/categories/categories_screen.dart';
import 'package:kibuo/ui/categories/category_form_screen.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late CategoryRepository repo;

  setUp(() {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'phone-1');
    repo = CategoryRepository(db);
  });
  tearDown(() => db.close());

  Future<void> start(
    WidgetTester tester, {
    Locale locale = const Locale('fr'),
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: KibuoTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
        home: CategoriesScreen(categories: repo),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field() => find.descendant(
    of: find.byType(CategoryFormScreen),
    matching: find.byType(TextField),
  );

  testWidgets('adding a category, then a subcategory under it', (tester) async {
    await start(tester);

    await tester.tap(find.text('Ajouter une catégorie'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle catégorie'), findsOneWidget);
    await tester.enterText(field(), 'Église');
    await tester.pump();
    await tester.tap(find.text('Créer la catégorie'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Église'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Église'), findsOneWidget);
    // Clear of « Ajouter une catégorie » at the bottom.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Église').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une sous-catégorie'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle sous-catégorie'), findsOneWidget);
    expect(find.text('Église'), findsOneWidget, reason: '« Dans »');
    await tester.enterText(field(), 'Offrande');
    await tester.pump();
    await tester.tap(find.text('Créer la sous-catégorie'));
    await tester.pumpAndSettle();

    final church = (await repo.categories(CategoryKind.out)).last;
    expect(church.subs.single.name, 'Offrande');
  });

  group('order (PRODUCT, 10 December 2026)', () {
    final fr = AppLocalizationsFr();

    Future<List<String?>> keys() async => [
      for (final c in await repo.categories(CategoryKind.out)) c.key,
    ];

    Future<List<String?>> subsOf(String key) async => [
      for (final s in (await repo.categories(
        CategoryKind.out,
      )).firstWhere((c) => c.key == key).subs)
        s.key,
    ];

    /// A long press on [what], then a slide of [dy], a little at a time.
    Future<void> holdAndSlide(
      WidgetTester tester,
      Finder what,
      double dy,
    ) async {
      final finger = await tester.startGesture(tester.getCenter(what));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(Offset(0, dy / 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();
    }

    testWidgets('Courses held and slid above Transport keeps its place; '
        'with TalkBack, « Descendre » takes it back down', (tester) async {
      await start(tester);
      final courses = find.text('Courses');
      final dy =
          tester.getCenter(find.text('Transport')).dy -
          tester.getCenter(courses).dy -
          8;
      await holdAndSlide(tester, courses, dy);
      expect((await keys()).take(3), ['food', 'groceries', 'transport']);

      final talkBack = tester.ensureSemantics();
      tester.semantics.customAction(
        find.semantics.byPredicate(
          (n) =>
              n.label == 'Courses' &&
              (n.getSemanticsData().customSemanticsActionIds?.isNotEmpty ??
                  false),
        ),
        CustomSemanticsAction(label: fr.categoryMoveDown),
      );
      await tester.pumpAndSettle();
      talkBack.dispose();
      expect((await keys()).take(3), ['food', 'transport', 'groceries']);
    });

    testWidgets('Marché let go on Courses goes there; « Annuler » puts it '
        'back', (tester) async {
      await start(tester);
      await tester.tap(find.bySemanticsLabel('Repas · 2 sous-catégories'));
      await tester.pumpAndSettle();
      final market = find.text('Marché');
      await holdAndSlide(
        tester,
        market,
        tester.getCenter(find.text('Courses')).dy - tester.getCenter(market).dy,
      );
      expect(await subsOf('groceries'), ['market']);
      expect(await subsOf('food'), ['restaurant']);
      expect(find.text(fr.categoryMoved('Marché', 'Courses')), findsOneWidget);

      await tester.tap(find.text(fr.toastUndo));
      await tester.pumpAndSettle();
      expect(await subsOf('food'), ['restaurant', 'market']);
      expect(await subsOf('groceries'), isEmpty);
    });

    testWidgets('« Dans » moves a subcategory to the category chosen', (
      tester,
    ) async {
      await start(tester);
      await tester.tap(find.bySemanticsLabel('Repas · 2 sous-catégories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marché'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CategoryFormScreen),
          matching: find.text('Repas'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(await subsOf('groceries'), ['market']);
      expect(find.text(fr.categoryMoved('Marché', 'Courses')), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });
  });
}
