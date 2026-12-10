import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/categories/category_form_screen.dart';
import 'package:kibuo/ui/categories/category_labels.dart';
import 'package:kibuo/ui/categories/order_tip.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/dashed_border.dart';
import 'package:kibuo/ui/kit/fitting.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/kit/segmented_tabs.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/kit/toast.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// Plus › Catégories (canvas: Catégories): expenses or income, each
/// category opening on its subcategories. Touching a name edits it. Holding
/// a line lifts it: slid, it takes its place among the others, and a
/// subcategory let go on another category goes there (PRODUCT and
/// DIRECTION, « Ranger les catégories », 10 December 2026; canvas OrdreA1
/// to OrdreA3).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, required this.categories, this.hints});

  final CategoryRepository categories;

  /// Shows the long press once, on the first visit (canvas OrdreAstuce).
  final HintStore? hints;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

/// A line held: where it came from, where it would land.
class _Held {
  _Held({
    required this.item,
    required this.parent,
    required this.from,
    required this.others,
    required this.height,
    required this.grab,
    required this.finger,
  }) : start = finger,
       slot = from;

  final CategoryInfo item;

  /// The category of a subcategory held; null for a category.
  final CategoryInfo? parent;

  /// Its place in its list when lifted.
  final int from;

  /// Its list without it.
  final List<CategoryInfo> others;
  final double height;

  /// From the top of the line to the finger.
  final double grab;

  /// The finger on the screen, and where it was when the line lifted.
  double finger;
  final double start;

  /// Where it would land among [others].
  int slot;

  /// For a subcategory: the other category under the finger.
  CategoryInfo? onto;

  /// The middles of [others], and the other categories' lines, in the
  /// list's content: read once the list has made its room.
  List<double>? middles;
  Map<String, (double, double)> lines = const {};
}

class _CategoriesScreenState extends State<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  CategoryKind _kind = CategoryKind.out;
  List<CategoryInfo> _list = const [];
  String? _open;

  /// A subcategory that has just arrived, on pale green a moment.
  String? _fresh;
  Timer? _freshTimer;
  bool _tip = false;

  _Held? _held;
  final _scroll = ScrollController();
  final _listKey = GlobalKey();
  final _stackKey = GlobalKey();
  final _keys = <String, GlobalKey>{};

  /// Near the top or the bottom of the list, the list follows the finger.
  late final Ticker _edge = createTicker(_followEdge);

  GlobalKey _keyOf(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _load();
    _maybeTip();
  }

  @override
  void dispose() {
    _edge.dispose();
    _freshTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await widget.categories.categories(_kind);
    if (mounted) setState(() => _list = list);
  }

  Future<void> _maybeTip() async {
    final hints = widget.hints;
    if (hints == null || await hints.categoriesOrderShown()) return;
    if (mounted) setState(() => _tip = true);
  }

  Future<void> _tipDone() async {
    setState(() => _tip = false);
    await widget.hints?.categoriesOrderDone();
  }

  Future<void> _form({CategoryInfo? parent, CategoryInfo? category}) async {
    final changed = await Navigator.of(context).push<Object>(
      MaterialPageRoute(
        builder: (_) => CategoryFormScreen(
          categories: widget.categories,
          kind: _kind,
          parent: parent,
          category: category,
        ),
      ),
    );
    if (changed == null || changed == false) return;
    await _load();
    if (changed is SubMoved && mounted) _arrived(changed);
  }

  /// [moved] is in its new category: open there, its line on pale green a
  /// moment, and « Annuler » in the message (PRODUCT, 10 December 2026).
  void _arrived(SubMoved moved) {
    final l = AppLocalizations.of(context);
    setState(() {
      _open = moved.to.id;
      _fresh = moved.sub.id;
    });
    _freshTimer?.cancel();
    _freshTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _fresh = null);
    });
    showKibuoToast(
      context,
      l.categoryMoved(categoryName(l, moved.sub), categoryName(l, moved.to)),
      action: l.toastUndo,
      onAction: () async {
        final was = moved.was;
        await widget.categories.moveSub(
          was.id,
          was.parentId,
          position: was.position,
        );
        if (!mounted) return;
        await _load();
        if (mounted) setState(() => _open = was.parentId);
      },
    );
  }

  static CategoryInfo _withSubs(CategoryInfo c, List<CategoryInfo> subs) =>
      CategoryInfo(
        id: c.id,
        kind: c.kind,
        icon: c.icon,
        removed: c.removed,
        parentId: c.parentId,
        key: c.key,
        name: c.name,
        color: c.color,
        subs: subs,
        formerSubs: c.formerSubs,
      );

  RenderBox? _box(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  /// The line under the finger at [at]: a category, or a subcategory of the
  /// one open, with that category.
  (CategoryInfo, CategoryInfo?)? _lineAt(Offset at) {
    bool under(String id) {
      final box = _box(_keys[id]);
      return box != null &&
          (Offset.zero & box.size).contains(box.globalToLocal(at));
    }

    for (final c in _list) {
      if (under(c.id)) return (c, null);
      if (_open != c.id) continue;
      for (final s in c.subs) {
        if (under(s.id)) return (s, c);
      }
    }
    return null;
  }

  void _lift(Offset at) {
    final line = _lineAt(at);
    final box = line == null ? null : _box(_keys[line.$1.id]);
    if (line == null || box == null) return;
    final (item, parent) = line;
    final list = parent?.subs ?? _list;
    final from = list.indexWhere((c) => c.id == item.id);
    if (from < 0) return;
    Haptics.tap();
    setState(() {
      // Holding a category closes the one open (DIRECTION).
      if (parent == null) _open = null;
      _held = _Held(
        item: item,
        parent: parent,
        from: from,
        others: [...list]..removeAt(from),
        height: box.size.height,
        grab: at.dy - box.localToGlobal(Offset.zero).dy,
        finger: at.dy,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    _edge.start();
  }

  /// The list's top on the screen.
  double? _viewTop() => _box(_listKey)?.localToGlobal(Offset.zero).dy;

  /// Reads where the other lines are, once the list has made its room.
  void _measure() {
    final held = _held;
    final top = _viewTop();
    if (held == null || top == null || !mounted) return;
    (double, double)? span(String id) {
      final box = _box(_keys[id]);
      if (box == null) return null;
      final y = box.localToGlobal(Offset.zero).dy - top + _scroll.offset;
      return (y, y + box.size.height);
    }

    final middles = <double>[];
    for (final c in held.others) {
      final s = span(c.id);
      if (s == null) return;
      middles.add((s.$1 + s.$2) / 2);
    }
    held
      ..middles = middles
      ..lines = {
        if (held.parent != null)
          for (final c in _list)
            if (c.id != held.parent!.id) c.id: ?span(c.id),
      };
    _place();
  }

  /// Where the line held would land, from the finger.
  void _place() {
    final held = _held;
    final middles = held?.middles;
    final top = _viewTop();
    if (held == null || middles == null || top == null) {
      setState(() {});
      return;
    }
    final finger = held.finger - top + _scroll.offset;
    final middle = finger - held.grab + held.height / 2;
    CategoryInfo? onto;
    for (final MapEntry(key: id, value: (from, to)) in held.lines.entries) {
      if (finger >= from && finger < to) {
        onto = _list.where((c) => c.id == id).firstOrNull;
      }
    }
    if (onto != null && onto.id != held.onto?.id) Haptics.tap();
    setState(() {
      held.slot = middles.where((m) => m < middle).length;
      held.onto = onto;
    });
  }

  void _slide(Offset at) {
    final held = _held;
    if (held == null) return;
    held.finger = at.dy;
    _place();
  }

  void _followEdge(Duration _) {
    final held = _held;
    final box = _box(_listKey);
    if (held == null || box == null || !_scroll.hasClients) return;
    // Not before the line has moved: holding the last line shows no scroll.
    if ((held.finger - held.start).abs() < 12) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    const edge = 48.0;
    const fastest = 10.0;
    final speed = held.finger < top + edge
        ? -fastest * ((top + edge - held.finger) / edge).clamp(0.0, 1.0)
        : held.finger > bottom - edge
        ? fastest * ((held.finger - bottom + edge) / edge).clamp(0.0, 1.0)
        : 0.0;
    if (speed == 0) return;
    final position = _scroll.position;
    final to = (position.pixels + speed).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (to == position.pixels) return;
    _scroll.jumpTo(to);
    _place();
  }

  Future<void> _letGo() async {
    final held = _held;
    _edge.stop();
    if (held == null) return;
    final parent = held.parent;
    final onto = held.onto;
    if (parent != null && onto != null) {
      Haptics.confirm();
      setState(() {
        _held = null;
        _list = [
          for (final c in _list)
            if (c.id == parent.id)
              _withSubs(c, [
                for (final s in c.subs)
                  if (s.id != held.item.id) s,
              ])
            else if (c.id == onto.id)
              _withSubs(c, [...c.subs, held.item])
            else
              c,
        ];
        _open = onto.id;
      });
      final was = await widget.categories.moveSub(held.item.id, onto.id);
      if (!mounted) return;
      await _load();
      if (mounted) _arrived((sub: held.item, to: onto, was: was));
      return;
    }
    final order = [...held.others]..insert(held.slot, held.item);
    final moved = held.slot != held.from;
    setState(() {
      _held = null;
      // In its place at once; kept in the base just after.
      if (moved) {
        _list = parent == null
            ? order
            : [
                for (final c in _list)
                  c.id == parent.id ? _withSubs(c, order) : c,
              ];
      }
    });
    if (!moved) return;
    Haptics.confirm();
    await widget.categories.reorder([for (final c in order) c.id]);
    await _load();
  }

  void _cancel() {
    if (_held == null) return;
    _edge.stop();
    setState(() => _held = null);
  }

  /// « Monter » ([by] −1) or « Descendre » (1), for TalkBack (PRODUCT, 10
  /// December 2026).
  Future<void> _step(CategoryInfo item, CategoryInfo? parent, int by) async {
    final list = [...(parent?.subs ?? _list)];
    final i = list.indexWhere((c) => c.id == item.id);
    final j = i + by;
    if (i < 0 || j < 0 || j >= list.length) return;
    list
      ..removeAt(i)
      ..insert(j, item);
    await widget.categories.reorder([for (final c in list) c.id]);
    await _load();
  }

  Map<CustomSemanticsAction, VoidCallback> _steps(
    AppLocalizations l,
    CategoryInfo item,
    CategoryInfo? parent,
  ) {
    final list = parent?.subs ?? _list;
    final i = list.indexWhere((c) => c.id == item.id);
    return {
      if (i > 0)
        CustomSemanticsAction(label: l.categoryMoveUp): () =>
            _step(item, parent, -1),
      if (i >= 0 && i < list.length - 1)
        CustomSemanticsAction(label: l.categoryMoveDown): () =>
            _step(item, parent, 1),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final held = _held;
    final page = Scaffold(
      appBar: AppBar(title: Text(l.categoriesTitle)),
      body: Stack(
        key: _stackKey,
        children: [
          GestureDetector(
            // TalkBack has « Monter » and « Descendre » on each line.
            excludeFromSemantics: true,
            onLongPressStart: (d) => _lift(d.globalPosition),
            onLongPressMoveUpdate: (d) => _slide(d.globalPosition),
            onLongPressEnd: (_) => _letGo(),
            onLongPressCancel: _cancel,
            child: ListView(
              key: _listKey,
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                SegmentedTabs(
                  items: [
                    (CategoryKind.out, l.categoriesExpenses),
                    (CategoryKind.into, l.categoriesIncome),
                  ],
                  value: _kind,
                  onPick: (kind) {
                    setState(() {
                      _kind = kind;
                      _open = null;
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 12),
                if (_list.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, box) {
                      final below = _below(context, l, box.maxWidth);
                      return Material(
                        color: KibuoColors.surface,
                        borderRadius: BorderRadius.circular(
                          KibuoTheme.radiusCard,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(children: _rows(l, below)),
                      );
                    },
                  ),
              ],
            ),
          ),
          if (held != null) _lifted(l, held),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: KibuoButton(label: l.categoriesAdd, onPressed: () => _form()),
      ),
    );
    if (!_tip) return page;
    return Stack(
      children: [
        page,
        Positioned.fill(child: OrderTip(onDone: _tipDone)),
      ],
    );
  }

  /// Every count under its name as soon as one name would not hold beside
  /// its count (owner, 4 December 2026).
  bool _below(BuildContext context, AppLocalizations l, double width) =>
      _list.any(
        (c) =>
            c.subs.isNotEmpty &&
            !textHolds(
              context,
              TextSpan(text: categoryName(l, c)),
              width -
                  _CategoryRow.around -
                  textWidth(
                    context,
                    TextSpan(text: l.categoriesSubCount(c.subs.length)),
                    style: _CategoryRow.countStyle,
                  ),
              style: _CategoryRow.nameStyle,
            ),
      );

  /// The card's lines: the categories, the one open with its
  /// subcategories, and, while a line is held, the room it would take.
  List<Widget> _rows(AppLocalizations l, bool below) {
    final held = _held;
    final aCategory = held != null && held.parent == null;
    final categories = aCategory ? held.others : _list;
    final rows = <Widget>[];
    var lastOpen = false;
    void add(Widget line, {bool open = false}) {
      if (rows.isNotEmpty && !open && !lastOpen) {
        rows.add(
          Divider(
            height: 1,
            indent: 14,
            endIndent: 14,
            color: KibuoColors.background,
          ),
        );
      }
      rows.add(line);
      lastOpen = open;
    }

    for (final (i, c) in categories.indexed) {
      if (aCategory && held.slot == i) add(_Room(height: held.height));
      final open = _open == c.id;
      final row = KeyedSubtree(
        key: _keyOf(c.id),
        child: _CategoryRow(
          category: c,
          name: categoryName(l, c),
          count: c.subs.isEmpty ? null : l.categoriesSubCount(c.subs.length),
          open: open,
          below: below,
          target: held?.onto?.id == c.id,
          steps: held == null ? _steps(l, c, null) : const {},
          onEdit: () => _form(category: c),
          onToggle: () => setState(() => _open = open ? null : c.id),
        ),
      );
      add(
        open
            ? Container(
                color: KibuoColors.fillSoft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    row,
                    ..._subs(l, c),
                    Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextAction(
                          label: l.categoriesAddSub,
                          onPressed: () => _form(parent: c),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : row,
        open: open,
      );
    }
    if (aCategory && held.slot == categories.length) {
      add(_Room(height: held.height));
    }
    return rows;
  }

  /// The subcategories of [c], open: while one of them is held, its room
  /// among them, or, above another category, its own place pale.
  List<Widget> _subs(AppLocalizations l, CategoryInfo c) {
    final held = _held;
    final mine = held != null && held.parent?.id == c.id;
    final roomy = mine && held.onto == null;
    final subs = roomy ? held.others : c.subs;
    return [
      for (final (i, s) in subs.indexed) ...[
        if (roomy && held.slot == i) _Room(height: held.height),
        if (mine && s.id == held.item.id)
          Opacity(opacity: 0.3, child: _SubRow(name: categoryName(l, s)))
        else
          KeyedSubtree(
            key: _keyOf(s.id),
            child: _SubRow(
              name: categoryName(l, s),
              fresh: _fresh == s.id,
              steps: held == null ? _steps(l, s, c) : const {},
              onTap: () => _form(category: s),
            ),
          ),
      ],
      if (roomy && held.slot == subs.length) _Room(height: held.height),
    ];
  }

  /// The line held, lifted under the finger (canvas OrdreA1, OrdreA2).
  Widget _lifted(AppLocalizations l, _Held held) {
    final stackTop = _box(_stackKey)?.localToGlobal(Offset.zero).dy ?? 0;
    var top = held.finger - held.grab - stackTop;
    // Above another category, it goes just under it, which stays in sight
    // with its green edge (canvas OrdreA2).
    final line = held.lines[held.onto?.id];
    final viewTop = _viewTop();
    if (line != null && viewTop != null) {
      top = line.$2 - _scroll.offset + viewTop - stackTop - 6;
    }
    final item = held.item;
    return Positioned(
      // A subcategory a little in, as it sits under its category.
      left: held.parent == null ? 16 : 40,
      right: 16,
      top: top,
      child: IgnorePointer(
        child: Transform.scale(
          scale: 1.03,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: _liftedLook(),
            child: held.parent == null
                ? _CategoryRow(
                    category: item,
                    name: categoryName(l, item),
                    count: item.subs.isEmpty
                        ? null
                        : l.categoriesSubCount(item.subs.length),
                    open: false,
                    below: false,
                    onEdit: () {},
                    onToggle: () {},
                  )
                : _SubRow(name: categoryName(l, item)),
          ),
        ),
      ),
    );
  }
}

/// A line held: white with a shadow by day; at night, raised like the
/// bottom bar, its edge drawn (SYSTEM, « la palette Nuit »).
BoxDecoration _liftedLook({double radius = KibuoTheme.radiusTile}) {
  final night = KibuoColors.isNight;
  return BoxDecoration(
    color: KibuoColors.bar,
    borderRadius: BorderRadius.circular(radius),
    border: night ? Border.all(color: KibuoColors.barEdge) : null,
    boxShadow: [
      BoxShadow(
        color: night ? KibuoColors.bottomBarShadow : const Color(0x3D0E1320),
        blurRadius: 34,
        offset: const Offset(0, 14),
      ),
    ],
  );
}

/// Where the line held would land: a dashed green edge on pale green
/// (DIRECTION, « Ranger les catégories »).
class _Room extends StatelessWidget {
  const _Room({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: DashedBorder(
          radius: 12,
          color: KibuoColors.accentDash,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: KibuoColors.accentTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// A subcategory of the category open: touching it edits it.
class _SubRow extends StatelessWidget {
  const _SubRow({
    required this.name,
    this.onTap,
    this.fresh = false,
    this.steps = const {},
  });

  final String name;
  final VoidCallback? onTap;

  /// Just arrived: on pale green a moment.
  final bool fresh;

  /// « Monter » and « Descendre », for TalkBack.
  final Map<CustomSemanticsAction, VoidCallback> steps;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      customSemanticsActions: steps,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          color: fresh
              ? KibuoColors.accentTint
              : KibuoColors.accentTint.withValues(alpha: 0),
          padding: const EdgeInsets.fromLTRB(52, 12, 16, 12),
          child: Text(name, style: KibuoType.rowLabel),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.name,
    required this.open,
    required this.onEdit,
    required this.onToggle,
    required this.below,
    this.count,
    this.target = false,
    this.steps = const {},
  });

  final CategoryInfo category;
  final String name;
  final String? count;
  final bool open;

  /// A subcategory held above it would go there: a green edge on pale
  /// green (canvas OrdreA2).
  final bool target;

  /// « Monter » and « Descendre », for TalkBack.
  final Map<CustomSemanticsAction, VoidCallback> steps;

  /// Its count under its name rather than beside it (DIRECTION, « Quand
  /// ça ne tient pas »).
  final bool below;

  /// Around the name: 16, the tile of 28, 8, the 8 before the chevron of
  /// 44, 8, and 4 before the count.
  static const around = 16.0 + 28 + 8 + 8 + 44 + 8 + 4;

  static TextStyle get nameStyle => KibuoType.rowLabel.weight(600);

  static TextStyle get countStyle => KibuoType.caption.copyWith(fontSize: 13);
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      color: open ? KibuoColors.fillSoft : null,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              customSemanticsActions: steps,
              child: InkWell(
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                  child: Row(
                    children: [
                      CategoryTile(category: category, colored: true),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: KibuoType.rowLabel.copyWith(
                                fontWeight: open ? FontWeight.w600 : null,
                                fontVariations: open
                                    ? const [FontVariation.weight(600)]
                                    : null,
                              ),
                            ),
                            if (count != null && below)
                              Text(count!, style: countStyle),
                          ],
                        ),
                      ),
                      if (count != null && !below) ...[
                        const SizedBox(width: 4),
                        Text(count!, style: countStyle),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The chevron opens the subcategories; it turns up when open.
          Semantics(
            label: count == null ? name : '$name · $count',
            button: true,
            expanded: open,
            excludeSemantics: true,
            child: InkWell(
              onTap: onToggle,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: KibuoTheme.heightTouch,
                child: Center(
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: open
                          ? KibuoColors.accentTintOpen
                          : KibuoColors.background,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      open ? KibuoIcons.caretUp : KibuoIcons.caretDown,
                      size: 16,
                      color: open ? KibuoColors.accent : KibuoColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
    if (!target) return row;
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: KibuoColors.accentTint,
                borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
                border: Border.all(color: KibuoColors.accent, width: 2),
              ),
            ),
          ),
        ),
        row,
      ],
    );
  }
}
