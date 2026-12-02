import 'package:kibuo/domain/categories/default_categories.dart';
import 'package:kibuo/domain/transactions/entry_total.dart';

/// « Pour bien démarrer » (PRODUCT, 2 December 2026): the first steps a new
/// app's Accueil offers, each ticking itself once done, in this order.
enum FirstStep { expense, monthStart, debt, budget, backup }

/// The steps fixed when the first launch ends: the backup's only when the
/// automatic backup was left off at step 4.
List<FirstStep> firstStepsAtStart({required bool backupOn}) => [
  for (final step in FirstStep.values)
    if (step != FirstStep.backup || !backupOn) step,
];

/// Whether an operation ticks « Noter une première dépense »: an expense
/// done, but neither a corrected balance nor a debt's or a receivable's
/// money.
bool isFirstExpense({
  required EntryKind kind,
  required String? categoryId,
  required String? debtId,
  required bool done,
}) =>
    kind == EntryKind.expense &&
    done &&
    debtId == null &&
    categoryId != adjustmentCategoryId(CategoryKind.out) &&
    !(categoryId != null && isDebtCategoryId(categoryId));

/// The card as it stands: its steps, in order, and those ticked.
class FirstStepsProgress {
  const FirstStepsProgress(this.steps, this.ticked);

  final List<FirstStep> steps;
  final Set<FirstStep> ticked;

  int get done => steps.where(ticked.contains).length;

  bool get complete => done == steps.length;
}

/// When the card leaves once every step is ticked: it stays, fully ticked,
/// until kibuo is opened again (from its icon, or back from the
/// background), then leaves for good. Found so at kibuo's start, it leaves
/// at once.
class FirstStepsEnd {
  var _opening = 0;
  int? _completeSince;
  var _loaded = false;

  /// kibuo came back to the screen.
  void opened() => _opening++;

  /// Whether the card, found [complete] by a load of Accueil, leaves now.
  bool leaves({required bool complete}) {
    final first = !_loaded;
    _loaded = true;
    if (!complete) {
      _completeSince = null;
      return false;
    }
    if (first) return true;
    final since = _completeSince ??= _opening;
    return since < _opening;
  }
}
