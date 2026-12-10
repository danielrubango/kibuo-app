import 'package:drift/drift.dart';
import 'package:kibuo/data/budget_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/domain/categories/category_color.dart';
import 'package:kibuo/domain/categories/default_categories.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/sync/hybrid_clock.dart';
import 'package:uuid/uuid.dart';

export 'package:kibuo/domain/categories/category_color.dart';
export 'package:kibuo/domain/categories/default_categories.dart';

/// Where a subcategory sits: its category and its place among the others,
/// so that « Annuler » puts it back (PRODUCT, 10 December 2026).
typedef SubPlace = ({String id, String parentId, int position});

/// A category as the screens show it, with its subcategories.
class CategoryInfo {
  const CategoryInfo({
    required this.id,
    required this.kind,
    required this.icon,
    required this.removed,
    this.parentId,
    this.key,
    this.name,
    this.color = CategoryColor.grey,
    this.subs = const [],
    this.formerSubs = const [],
  });

  final String id;
  final CategoryKind kind;
  final String? parentId;

  /// A provided category's key; its name comes from the app's language
  /// while [name] is null.
  final String? key;
  final String? name;
  final String icon;
  final bool removed;

  /// Its colour, or its category's for a subcategory (ADR 0014).
  final CategoryColor color;

  /// Its subcategories still offered.
  final List<CategoryInfo> subs;

  /// Its subcategories taken out of the choices: their operations keep
  /// them, so they still count with it (PRODUCT, « Retirer la catégorie »).
  final List<CategoryInfo> formerSubs;

  /// It and all its subcategories, removed ones included: what adds up
  /// under it in a budget, the Aperçu or a filter.
  Set<String> get family => {
    id,
    for (final s in subs) s.id,
    for (final s in formerSubs) s.id,
  };
}

/// The user's categories, provided ones included. Every write carries the
/// sync metadata of ADR 0003.
class CategoryRepository {
  CategoryRepository(this._db);

  final KibuoDatabase _db;
  HybridClock? _clock;

  static const _seeded = 'categories_seeded';
  static const _adjustSeeded = 'categories_adjust_seeded';

  Future<int> _nextVersion() async {
    _clock ??= HybridClock(last: await _db.lastVersion());
    return _clock!.next();
  }

  static String _cleanName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError.value(name, 'name', 'is empty');
    return clean;
  }

  /// Adds the provided categories once. Their ids are fixed (« default-
  /// food »), so two phones that start apart do not end up with two « Repas »
  /// once synced.
  ///
  /// Two screens may ask at once (the home and the list, at start): they
  /// share the same setup instead of writing it twice.
  Future<void> _ensureProvided() =>
      _providing[_db] ??= _provide().whenComplete(() => _providing[_db] = null);

  static final _providing = Expando<Future<void>>();

  Future<void> _provide() async {
    final flag = await (_db.select(
      _db.preferences,
    )..where((p) => p.name.equals(_seeded))).getSingleOrNull();
    if (flag != null) return;
    await _db.transaction(() async {
      Future<void> add(
        CategoryKind kind,
        DefaultCategory c,
        int position,
        String? parent,
      ) async {
        await _db
            .into(_db.categories)
            .insertOnConflictUpdate(
              CategoriesCompanion.insert(
                id: 'default-${c.key}',
                version: await _nextVersion(),
                deviceId: _db.deviceId,
                kind: kind.stored,
                parentId: Value(parent),
                key: Value(c.key),
                icon: c.icon,
                position: position,
                color: Value(parent == null ? providedColor(c.key).name : null),
              ),
            );
        for (final (i, sub) in c.subs.indexed) {
          await add(kind, sub, i + 1, 'default-${c.key}');
        }
      }

      for (final (i, c) in defaultExpenses.indexed) {
        await add(CategoryKind.out, c, i + 1, null);
      }
      for (final (i, c) in defaultIncome.indexed) {
        await add(CategoryKind.into, c, i + 1, null);
      }
      await _db
          .into(_db.preferences)
          .insert(
            PreferencesCompanion.insert(
              id: const Uuid().v7(),
              version: await _nextVersion(),
              deviceId: _db.deviceId,
              name: _seeded,
              value: 'true',
            ),
          );
    });
  }

  /// « Régularisation » came after the first categories: added once, at the
  /// end of each list, for new and older data alike.
  Future<void> _ensureAdjustments() =>
      _adjusting[_db] ??= _adjust().whenComplete(() => _adjusting[_db] = null);

  static final _adjusting = Expando<Future<void>>();

  Future<void> _adjust() async {
    final flag = await (_db.select(
      _db.preferences,
    )..where((p) => p.name.equals(_adjustSeeded))).getSingleOrNull();
    if (flag != null) return;
    await _db.transaction(() async {
      for (final (kind, c) in [
        (CategoryKind.out, adjustmentExpense),
        (CategoryKind.into, adjustmentIncome),
      ]) {
        final last = _db.categories.position.max();
        final position =
            await (_db.selectOnly(_db.categories)
                  ..addColumns([last])
                  ..where(
                    _db.categories.kind.equals(kind.stored) &
                        _db.categories.parentId.isNull(),
                  ))
                .map((r) => r.read(last))
                .getSingle() ??
            0;
        await _db
            .into(_db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: adjustmentCategoryId(kind),
                version: await _nextVersion(),
                deviceId: _db.deviceId,
                kind: kind.stored,
                key: Value(c.key),
                icon: c.icon,
                position: position + 1,
                color: Value(CategoryColor.grey.name),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await _db
          .into(_db.preferences)
          .insert(
            PreferencesCompanion.insert(
              id: const Uuid().v7(),
              version: await _nextVersion(),
              deviceId: _db.deviceId,
              name: _adjustSeeded,
              value: 'true',
            ),
          );
    });
  }

  /// The categories of [kind] still offered, in order, each with its own
  /// subcategories still offered, and those taken out of the choices
  /// ([CategoryInfo.formerSubs]).
  Future<List<CategoryInfo>> categories(CategoryKind kind) =>
      _list(kind, removed: false);

  /// Every category of [kind], removed ones too: what the operations
  /// already noted can name, as the Aperçu does (PRODUCT: « ses opérations
  /// la gardent »). Never a choice; never the debts' own categories, which
  /// no list shows.
  Future<List<CategoryInfo>> everyCategory(CategoryKind kind) =>
      _list(kind, removed: true);

  Future<List<CategoryInfo>> _list(
    CategoryKind kind, {
    required bool removed,
  }) async {
    await _ensureProvided();
    await _ensureAdjustments();
    final rows =
        await (_db.select(_db.categories)
              ..where((c) => c.deleted.not() & c.kind.equals(kind.stored))
              ..orderBy([
                (c) => OrderingTerm.asc(c.position),
                // Two at the same place keep one order on every phone.
                (c) => OrderingTerm.asc(c.id),
              ]))
            .get();
    final top = [
      for (final r in rows)
        if (r.parentId == null &&
            (removed ? !isDebtCategoryId(r.id) : !r.removed))
          r,
    ];
    return [
      for (final r in top)
        _info(
          r,
          subs: [
            for (final s in rows)
              if (s.parentId == r.id && !s.removed)
                _info(s, color: _colorOf(r)),
          ],
          formerSubs: [
            for (final s in rows)
              if (s.parentId == r.id && s.removed) _info(s, color: _colorOf(r)),
          ],
        ),
    ];
  }

  /// A category's own colour; one older than its column falls back on its
  /// starting colour.
  static CategoryColor _colorOf(CategoryRow r) =>
      CategoryColor.named(r.color) ??
      (r.key == null ? CategoryColor.grey : providedColor(r.key!));

  /// One category, removed or not (old operations keep showing it).
  Future<CategoryInfo?> category(String id) async {
    await _ensureProvided();
    Future<CategoryRow?> read(String id) => (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    final row = await read(id);
    if (row == null) return null;
    final parent = row.parentId == null ? null : await read(row.parentId!);
    return _info(row, color: _colorOf(parent ?? row));
  }

  static CategoryInfo _info(
    CategoryRow r, {
    CategoryColor? color,
    List<CategoryInfo> subs = const [],
    List<CategoryInfo> formerSubs = const [],
  }) => CategoryInfo(
    id: r.id,
    kind: CategoryKind.fromStored(r.kind),
    parentId: r.parentId,
    key: r.key,
    name: r.name,
    icon: r.icon,
    removed: r.removed,
    color: color ?? _colorOf(r),
    subs: subs,
    formerSubs: formerSubs,
  );

  /// Adds a category, last of its siblings; under [parentId] for a
  /// subcategory, which takes no colour. Without [color], a category takes
  /// the least used of its list (ADR 0014). Returns its id.
  Future<String> create({
    required CategoryKind kind,
    required String name,
    required String icon,
    String? parentId,
    CategoryColor? color,
  }) async {
    final clean = _cleanName(name);
    await _ensureProvided();
    await _ensureAdjustments();
    final last = _db.categories.position.max();
    final query = _db.selectOnly(_db.categories)
      ..addColumns([last])
      ..where(
        (parentId == null
                ? _db.categories.parentId.isNull()
                : _db.categories.parentId.equals(parentId)) &
            _db.categories.kind.equals(kind.stored),
      );
    final position = await query.map((r) => r.read(last)).getSingle() ?? 0;
    final own = parentId == null ? color ?? await nextColor(kind) : null;
    final id = const Uuid().v7();
    await _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            version: await _nextVersion(),
            deviceId: _db.deviceId,
            kind: kind.stored,
            parentId: Value(parentId),
            name: Value(clean),
            icon: icon,
            position: position + 1,
            color: Value(own?.name),
          ),
        );
    return id;
  }

  /// The colour a new category of [kind] would take: the least used of its
  /// list (ADR 0014).
  Future<CategoryColor> nextColor(CategoryKind kind) async {
    await _ensureProvided();
    final siblings =
        await (_db.select(_db.categories)..where(
              (c) =>
                  c.deleted.not() &
                  c.removed.not() &
                  c.parentId.isNull() &
                  c.kind.equals(kind.stored),
            ))
            .get();
    return leastUsed([for (final r in siblings) _colorOf(r)]);
  }

  /// Renames [id] (a null [name] keeps the current one, so a provided
  /// category keeps following the app's language), sets its icon and, when
  /// given, its colour.
  Future<void> update(
    String id, {
    String? name,
    required String icon,
    CategoryColor? color,
  }) => _write(
    _db.categories.id.equals(id),
    CategoriesCompanion(
      name: name == null ? const Value.absent() : Value(_cleanName(name)),
      icon: Value(icon),
      color: color == null ? const Value.absent() : Value(color.name),
    ),
  );

  /// Puts the categories of one list, or the subcategories of one category,
  /// in the order of [ids], first to last (PRODUCT, 10 December 2026). Only
  /// those whose place changes are written.
  Future<void> reorder(List<String> ids) => _db.transaction(() async {
    final rows = await (_db.select(
      _db.categories,
    )..where((c) => c.id.isIn(ids))).get();
    final byId = {for (final r in rows) r.id: r};
    final first = ids.isEmpty ? null : byId[ids.first];
    if (first == null ||
        rows.length != ids.length ||
        rows.any((r) => r.parentId != first.parentId || r.kind != first.kind)) {
      throw ArgumentError.value(ids, 'ids', 'are not siblings');
    }
    for (final (i, id) in ids.indexed) {
      if (byId[id]!.position == i + 1) continue;
      await _write(
        _db.categories.id.equals(id),
        CategoriesCompanion(position: Value(i + 1)),
      );
    }
  });

  /// Moves the subcategory [id] into the category [parentId] of the same
  /// list, last of its subcategories, or at [position] to put it back
  /// (PRODUCT, 10 December 2026). Its operations, budgets and recurrences
  /// follow it, as they find it by its id; it shows its new category's
  /// colour. Returns where it was.
  Future<SubPlace> moveSub(String id, String parentId, {int? position}) =>
      _db.transaction(() async {
        Future<CategoryRow?> read(String id) => (_db.select(
          _db.categories,
        )..where((c) => c.id.equals(id))).getSingleOrNull();
        final sub = await read(id);
        final to = await read(parentId);
        if (sub == null || sub.deleted || sub.removed || sub.parentId == null) {
          throw ArgumentError.value(id, 'id', 'is not a subcategory offered');
        }
        if (to == null ||
            to.deleted ||
            to.removed ||
            to.parentId != null ||
            to.kind != sub.kind) {
          throw ArgumentError.value(
            parentId,
            'parentId',
            'is not a category of its list',
          );
        }
        final was = (id: id, parentId: sub.parentId!, position: sub.position);
        if (to.id == sub.parentId && position == null) return was;
        final last = _db.categories.position.max();
        final end =
            await (_db.selectOnly(_db.categories)
                  ..addColumns([last])
                  ..where(_db.categories.parentId.equals(parentId)))
                .map((r) => r.read(last))
                .getSingle() ??
            0;
        await _write(
          _db.categories.id.equals(id),
          CategoriesCompanion(
            parentId: Value(parentId),
            position: Value(position ?? end + 1),
          ),
        );
        return was;
      });

  /// The amount of [id]'s budget, said in the removal sheet.
  Future<Money?> budgetOf(String id) => BudgetRepository(_db).ofCategory(id);

  /// Takes [id] and its subcategories out of the choices; its budget, if
  /// any, is deleted with it.
  Future<void> remove(String id) => _db.transaction(() async {
    await _write(
      _db.categories.id.equals(id) | _db.categories.parentId.equals(id),
      const CategoriesCompanion(removed: Value(true)),
    );
    await BudgetRepository(_db).deleteOfCategory(id);
  });

  Future<void> _write(
    Expression<bool> which,
    CategoriesCompanion changes,
  ) async {
    await (_db.update(_db.categories)..where((_) => which)).write(
      changes.copyWith(
        version: Value(await _nextVersion()),
        deviceId: Value(_db.deviceId),
      ),
    );
  }
}
