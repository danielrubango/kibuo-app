import 'package:flutter/material.dart';
import 'package:kibuo/data/budget_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/first_steps_store.dart';
import 'package:kibuo/data/month_start_store.dart';
import 'package:kibuo/domain/start/first_steps.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/share_bar.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';

/// Reads « Pour bien démarrer » for Accueil (PRODUCT, 2 December 2026),
/// ticking for good the steps done since it last looked.
class FirstStepsLoader {
  FirstStepsLoader({required this.db, required this.data})
    : store = FirstStepsStore(db);

  final KibuoDatabase db;
  final EntryData data;
  final FirstStepsStore store;

  /// The card; null on an app without it, or once it left.
  Future<FirstStepsProgress?> load() async {
    final steps = await store.steps();
    if (steps.isEmpty) return null;
    final ticked = await store.ticked();
    final now = <FirstStep>{};
    for (final step in steps) {
      if (!ticked.contains(step) && await _done(step)) now.add(step);
    }
    if (now.isNotEmpty) await store.tick(now);
    return FirstStepsProgress(steps, {...ticked, ...now});
  }

  Future<bool> _done(FirstStep step) async => switch (step) {
    FirstStep.expense => (await data.transactions.all()).any(
      (t) => isFirstExpense(
        kind: t.kind,
        categoryId: t.categoryId,
        debtId: t.debtId,
        done: t.counts,
      ),
    ),
    FirstStep.monthStart => await MonthStartStore(db).chosen(),
    FirstStep.debt => (await data.debts?.debts() ?? const []).isNotEmpty,
    FirstStep.budget => (await BudgetRepository(db).budgets()).isNotEmpty,
    FirstStep.backup => (await data.backups?.state())?.auto ?? false,
  };
}

/// « Pour bien démarrer » on a new app's Accueil (canvas DemarrerA): the
/// title and how many steps are ticked, their bar, the steps, and
/// « Masquer ». A step not ticked yet opens where it is done; ticked, it
/// greys and opens nothing.
class FirstStepsCard extends StatelessWidget {
  const FirstStepsCard({
    super.key,
    required this.progress,
    required this.onOpen,
    required this.onHide,
  });

  final FirstStepsProgress progress;
  final ValueChanged<FirstStep> onOpen;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final steps = progress.steps;
    return Material(
      color: KibuoColors.surface,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        l.firstStepsTitle,
                        style: KibuoType.cardTitle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l.firstStepsCount(progress.done, steps.length),
                      style: KibuoType.help,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ShareBar(
                  share: progress.done / steps.length,
                  color: KibuoColors.accent,
                  track: KibuoColors.track,
                ),
              ],
            ),
          ),
          for (final (i, step) in steps.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ColoredBox(
                  color: KibuoColors.track,
                  child: const SizedBox(height: 1),
                ),
              ),
            _StepRow(
              step: step,
              done: progress.ticked.contains(step),
              onTap: () => onOpen(step),
            ),
          ],
          InkWell(
            onTap: onHide,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                l.firstStepsHide,
                textAlign: TextAlign.center,
                style: KibuoType.body
                    .weight(600)
                    .copyWith(color: KibuoColors.inkSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A step: its round mark, its name and the line under it, a caret; once
/// ticked, the green mark and the name alone, in grey.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.done, required this.onTap});

  final FirstStep step;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (name, help) = switch (step) {
      FirstStep.expense => (l.firstStepExpense, l.firstStepExpenseHelp),
      FirstStep.monthStart => (
        l.firstStepMonthStart,
        l.firstStepMonthStartHelp,
      ),
      FirstStep.debt => (l.firstStepDebt, l.firstStepDebtHelp),
      FirstStep.budget => (l.firstStepBudget, l.firstStepBudgetHelp),
      FirstStep.backup => (l.firstStepBackup, l.firstStepBackupHelp),
    };
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          _Mark(done: done),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: KibuoType.rowLabel.copyWith(
                    color: done ? KibuoColors.inkSecondary : KibuoColors.ink,
                  ),
                ),
                if (!done)
                  Text(
                    help,
                    style: KibuoType.caption.copyWith(height: 16 / 12),
                  ),
              ],
            ),
          ),
          if (!done) ...[
            const SizedBox(width: 12),
            Icon(KibuoIcons.caretRight, size: 16, color: KibuoColors.inkMuted),
          ],
        ],
      ),
    );
    return Semantics(
      checked: done,
      button: !done,
      child: done ? row : InkWell(onTap: onTap, child: row),
    );
  }
}

/// Round, 24: a grey ring, or green with a check once the step is done.
class _Mark extends StatelessWidget {
  const _Mark({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? KibuoColors.accent : null,
      border: done
          ? null
          : Border.all(color: KibuoColors.lineStrong, width: 1.8),
    ),
    alignment: Alignment.center,
    child: done
        ? Icon(KibuoIcons.checkBold, size: 15, color: KibuoColors.surface)
        : null,
  );
}
