import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/database.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late CategoryRepository repo;

  setUp(() {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'phone-1');
    repo = CategoryRepository(db);
  });
  tearDown(() => db.close());

  test(
    'the provided categories come once, in order, with subcategories',
    () async {
      final out = await repo.categories(CategoryKind.out);
      expect(
        [for (final c in out) c.key],
        [
          'food',
          'transport',
          'groceries',
          'housing',
          'communication',
          'health',
          'school',
          'family',
          'outings',
          'contributions',
          'otherExpense',
          'adjustExpense',
        ],
      );
      final transport = out[1];
      expect(
        [for (final s in transport.subs) s.key],
        ['taxi', 'motoTaxi', 'bus', 'fuel', 'toll'],
      );
      expect(transport.name, isNull, reason: 'named by the app’s language');

      await repo.categories(CategoryKind.out);
      expect(await repo.categories(CategoryKind.out), hasLength(12));
      expect(
        [for (final c in await repo.categories(CategoryKind.into)) c.key],
        [
          'salary',
          'business',
          'giftReceived',
          'refund',
          'otherIncome',
          'adjustIncome',
        ],
      );
    },
  );

  test('a renamed category keeps its new name', () async {
    final food = (await repo.categories(CategoryKind.out)).first;
    await repo.update(food.id, name: ' Nourriture ', icon: 'basket');

    final again = (await repo.categories(CategoryKind.out)).first;
    expect(again.name, 'Nourriture');
    expect(again.icon, 'basket');
  });

  test('a new category goes last, a subcategory under its parent', () async {
    final id = await repo.create(
      kind: CategoryKind.out,
      name: 'Église',
      icon: 'church',
    );
    final transport = (await repo.categories(CategoryKind.out))[1];
    await repo.create(
      kind: CategoryKind.out,
      name: 'Train',
      icon: 'bus',
      parentId: transport.id,
    );

    final out = await repo.categories(CategoryKind.out);
    expect(out.last.id, id);
    expect(out.last.name, 'Église');
    expect(out[1].subs.last.name, 'Train');
  });

  test('a name is required', () async {
    expect(
      () => repo.create(kind: CategoryKind.into, name: ' ', icon: 'tag'),
      throwsArgumentError,
    );
  });

  test('removing a category removes its subcategories too', () async {
    final transport = (await repo.categories(CategoryKind.out))[1];
    await repo.remove(transport.id);

    final out = await repo.categories(CategoryKind.out);
    expect([for (final c in out) c.key], isNot(contains('transport')));
    expect(
      await repo.category(transport.subs.first.id),
      isNotNull,
      reason: 'old operations keep it',
    );
    expect((await repo.category(transport.subs.first.id))!.removed, isTrue);
  });

  test('a removed subcategory stays with its category, out of the choices '
      '(found on 10 December 2026)', () async {
    await repo.categories(CategoryKind.out);
    await repo.remove('default-market');
    final food = (await repo.categories(CategoryKind.out))
        .firstWhere((c) => c.key == 'food');
    expect([for (final s in food.subs) s.key], ['restaurant']);
    expect([for (final s in food.formerSubs) s.key], ['market']);
    expect(food.family, {
      'default-food',
      'default-restaurant',
      'default-market',
    });
  });

  test('every category, removed ones too, names what operations noted; '
      'never the debts\'', () async {
    await repo.categories(CategoryKind.out);
    await repo.remove('default-outings');
    final every = await repo.everyCategory(CategoryKind.out);
    final outings = every.firstWhere((c) => c.key == 'outings');
    expect(outings.removed, isTrue);
    expect([
      for (final c in await repo.categories(CategoryKind.out)) c.key,
    ], isNot(contains('outings')));
    await (db.into(db.categories)).insert(
      CategoriesCompanion.insert(
        id: 'default-debtOut',
        version: 1,
        deviceId: 'phone-1',
        kind: 'out',
        key: const Value('debtOut'),
        icon: 'handCoins',
        position: 0,
        removed: const Value(true),
      ),
    );
    expect([
      for (final c in await repo.everyCategory(CategoryKind.out)) c.id,
    ], isNot(contains('default-debtOut')));
  });

  test('removed provided categories never come back', () async {
    for (final c in await repo.categories(CategoryKind.into)) {
      await repo.remove(c.id);
    }
    expect(await repo.categories(CategoryKind.into), isEmpty);
    expect(await repo.categories(CategoryKind.into), isEmpty);
  });

  test('a provided category can be read before the lists are', () async {
    expect((await repo.category('default-taxi'))!.key, 'taxi');
  });

  test('« Régularisation » closes both lists, even for older data', () async {
    final out = await repo.categories(CategoryKind.out);
    final into = await repo.categories(CategoryKind.into);
    expect(out.last.id, adjustmentCategoryId(CategoryKind.out));
    expect(into.last.id, adjustmentCategoryId(CategoryKind.into));
    expect(out.last.key, 'adjustExpense');

    // Data seeded before it existed gets it once, at the end.
    await (db.delete(
      db.categories,
    )..where((c) => c.key.isIn(['adjustExpense', 'adjustIncome']))).go();
    await (db.delete(
      db.preferences,
    )..where((p) => p.name.equals('categories_adjust_seeded'))).go();
    final again = CategoryRepository(db);
    final out2 = await again.categories(CategoryKind.out);
    expect(out2.last.key, 'adjustExpense');
    expect(out2.where((c) => c.key == 'adjustExpense'), hasLength(1));
  });

  test('two screens asking at once: the categories are made once', () async {
    final other = CategoryRepository(db);
    final both = await Future.wait([
      repo.categories(CategoryKind.out),
      other.categories(CategoryKind.out),
    ]);
    expect(both[0].length, both[1].length);
    expect((await repo.categories(CategoryKind.out)).length, both[0].length);
  });

  group('colours (ADR 0014)', () {
    test('the provided categories come with their colour', () async {
      final out = await repo.categories(CategoryKind.out);
      final food = out.firstWhere((c) => c.key == 'food');
      expect(food.color, CategoryColor.rose);
      expect(
        out.firstWhere((c) => c.key == 'otherExpense').color,
        CategoryColor.grey,
      );
      // A subcategory shows its category's colour.
      expect(food.subs.first.color, CategoryColor.rose);
      final income = await repo.categories(CategoryKind.into);
      expect(
        income.firstWhere((c) => c.key == 'salary').color,
        CategoryColor.mint,
      );
    });

    test('a new category takes the least used colour of its list', () async {
      final id = await repo.create(
        kind: CategoryKind.out,
        name: 'Moto',
        icon: 'motorcycle',
      );
      final out = await repo.categories(CategoryKind.out);
      final used = [
        for (final c in out)
          if (c.id != id) c.color,
      ];
      expect((await repo.category(id))!.color, leastUsed(used));
    });

    test('a new category can be given its colour', () async {
      final id = await repo.create(
        kind: CategoryKind.into,
        name: 'Loyers',
        icon: 'house',
        color: CategoryColor.lavender,
      );
      expect((await repo.category(id))!.color, CategoryColor.lavender);
    });

    test('a subcategory, read alone, shows its category\'s colour', () async {
      await repo.categories(CategoryKind.out);
      expect(
        (await repo.category('default-restaurant'))!.color,
        CategoryColor.rose,
      );
    });

    test('changing the colour keeps the name and the icon', () async {
      await repo.categories(CategoryKind.out);
      await repo.update(
        'default-food',
        icon: 'forkKnife',
        color: CategoryColor.sky,
      );
      final food = (await repo.category('default-food'))!;
      expect(food.color, CategoryColor.sky);
      expect(food.icon, 'forkKnife');
      expect(food.name, isNull);
    });
  });

  group('order and moves (PRODUCT, 10 December 2026)', () {
    List<String?> keys(List<CategoryInfo> list) => [
      for (final c in list) c.key,
    ];

    Future<int> version(String id) async => (await (db.select(
      db.categories,
    )..where((c) => c.id.equals(id))).getSingle()).version;

    test('the categories keep the order they are given', () async {
      final out = await repo.categories(CategoryKind.out);
      final before = await version('default-groceries');
      final ids = [for (final c in out) c.id]
        ..remove('default-groceries')
        ..insert(0, 'default-groceries');
      await repo.reorder(ids);

      final again = await repo.categories(CategoryKind.out);
      expect(keys(again).take(3), ['groceries', 'food', 'transport']);
      expect(again.length, out.length);
      expect(
        await version('default-groceries'),
        greaterThan(before),
        reason: 'a new version for the sync (ADR 0003)',
      );
      expect(keys(await repo.categories(CategoryKind.into)).first, 'salary');

      // A new one still comes last.
      final id = await repo.create(
        kind: CategoryKind.out,
        name: 'Église',
        icon: 'church',
      );
      expect((await repo.categories(CategoryKind.out)).last.id, id);
    });

    test('the subcategories of a category keep theirs', () async {
      await repo.categories(CategoryKind.out);
      await repo.reorder([
        'default-bus',
        'default-taxi',
        'default-motoTaxi',
        'default-fuel',
        'default-toll',
      ]);
      final transport = (await repo.categories(CategoryKind.out))
          .firstWhere((c) => c.key == 'transport');
      expect(keys(transport.subs), ['bus', 'taxi', 'motoTaxi', 'fuel', 'toll']);
    });

    test('only siblings are put in order together', () async {
      await repo.categories(CategoryKind.out);
      expect(
        () => repo.reorder(['default-food', 'default-taxi']),
        throwsArgumentError,
      );
      expect(
        () => repo.reorder(['default-food', 'default-salary']),
        throwsArgumentError,
      );
    });

    test('a subcategory moves to the end of another category, with its '
        'colour, and goes back to its place', () async {
      await repo.categories(CategoryKind.out);
      await repo.create(
        kind: CategoryKind.out,
        name: 'Pain',
        icon: 'basket',
        parentId: 'default-groceries',
      );
      final was = await repo.moveSub('default-market', 'default-groceries');

      var out = await repo.categories(CategoryKind.out);
      CategoryInfo named(String key) => out.firstWhere((c) => c.key == key);
      expect(keys(named('food').subs), ['restaurant']);
      expect(
        [for (final s in named('groceries').subs) s.key ?? s.name],
        ['Pain', 'market'],
      );
      expect(
        (await repo.category('default-market'))!.color,
        named('groceries').color,
      );

      await repo.moveSub(was.id, was.parentId, position: was.position);
      out = await repo.categories(CategoryKind.out);
      expect(keys(named('food').subs), ['restaurant', 'market']);
      expect([for (final s in named('groceries').subs) s.name], ['Pain']);
    });

    test('a subcategory moves only into a category of its own tab', () async {
      await repo.categories(CategoryKind.out);
      await repo.categories(CategoryKind.into);
      expect(
        () => repo.moveSub('default-market', 'default-salary'),
        throwsArgumentError,
        reason: 'an expense among the income',
      );
      expect(
        () => repo.moveSub('default-market', 'default-taxi'),
        throwsArgumentError,
        reason: 'one level of subcategories',
      );
      expect(
        () => repo.moveSub('default-food', 'default-groceries'),
        throwsArgumentError,
        reason: 'a category does not become a subcategory',
      );
      await repo.remove('default-outings');
      expect(
        () => repo.moveSub('default-market', 'default-outings'),
        throwsArgumentError,
        reason: 'a removed category is out of the choices',
      );
      expect(keys((await repo.categories(CategoryKind.out)).first.subs), [
        'restaurant',
        'market',
      ]);
    });
  });
}
