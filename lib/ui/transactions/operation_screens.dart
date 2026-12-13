import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/attachment_repository.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/accounts/account_form_screen.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/clock.dart';
import 'package:kibuo/ui/kit/fields.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/lock/protect_sheet.dart';
import 'package:kibuo/ui/money/money_format.dart';
import 'package:kibuo/ui/obligations/debt_screen.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/attachments_card.dart';
import 'package:kibuo/ui/transactions/entry_flow.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';
import 'package:kibuo/ui/transactions/entry_sheets.dart';
import 'package:kibuo/ui/transactions/overdraft_check.dart';

/// The detail of an operation (canvas OperationDetailBas): the category,
/// the amount and the frozen rate, the fields, the note, « Dupliquer »;
/// « Modifier » at the top.
class OperationDetailScreen extends StatefulWidget {
  const OperationDetailScreen({
    super.key,
    required this.data,
    required this.id,
  });

  final EntryData data;
  final String id;

  @override
  State<OperationDetailScreen> createState() => _OperationDetailScreenState();
}

class _OperationDetailScreenState extends State<OperationDetailScreen> {
  TransactionInfo? _t;
  OperationLabels? _labels;
  bool _noteOpen = false;
  List<AttachmentInfo> _attachments = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await widget.data.transactions.get(widget.id);
    if (!mounted) return;
    if (t == null) {
      // Gone (deleted elsewhere): back to the list.
      Navigator.of(context).pop();
      return;
    }
    final labels = await OperationLabels.of(context, widget.data, t);
    final attachments = await widget.data.attachments.list(t.id);
    if (mounted) {
      setState(() {
        _t = t;
        _labels = labels;
        _attachments = attachments;
      });
    }
  }

  Future<void> _edit() async {
    // A debt's operation: only its account and its date (PRODUCT).
    if (_t!.debtId != null) {
      final saved = await showKibuoSheet<bool>(
        context,
        title: AppLocalizations.of(context).currenciesEdit,
        builder: (_) => _DebtOperationSheet(data: widget.data, t: _t!),
      );
      if (saved == true) await _load();
      return;
    }
    await runEntry(
      context,
      widget.data,
      kind: _t!.kind,
      initial: _t,
      editing: true,
    );
    await _load();
  }

  /// « Supprimer cette dépense ? » (canvas DelConfirm): the operation as
  /// saved, what deleting does to its account, then « Supprimer ».
  Future<void> _confirmDelete() async {
    final saved = _t!;
    final l = AppLocalizations.of(context);
    final labels = await OperationLabels.of(context, widget.data, saved);
    // Deleting an income (or what a transfer brought) may take its account
    // below its floor (PRODUCT: Découvert).
    final refusal = checkOverdraft(
      accounts: await widget.data.accounts.accounts(),
      before: effectsOf(saved),
      beforeDate: saved.date,
      after: const {},
      date: saved.date,
    );
    if (!mounted) return;
    final amount = context.money(saved.total.total);
    final choice = await showKibuoSheet<_DeleteChoice>(
      context,
      title: switch (saved.kind) {
        EntryKind.expense => l.entryDeleteExpenseTitle,
        EntryKind.income => l.entryDeleteIncomeTitle,
        EntryKind.transfer => l.entryDeleteTransferTitle,
      },
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KibuoColors.surface,
              borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
            ),
            child: Row(
              children: [
                OperationTile(kind: saved.kind, labels: labels, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Named like its row in the list (board NomLigneA,
                      // owner, 12 December 2026): its name, then its
                      // category on the grey line.
                      Text(
                        labels.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KibuoType.rowLabel.copyWith(
                          fontWeight: FontWeight.w600,
                          fontVariations: const [FontVariation.weight(600)],
                        ),
                      ),
                      Text(
                        labels.grey(
                          '${labels.account} · '
                          '${operationWhen(context, saved.date, DateTime.now())}',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: KibuoType.caption,
                      ),
                    ],
                  ),
                ),
                Text(
                  signedTotal(context, saved),
                  style: KibuoType.itemName.copyWith(
                    color: kindColors(saved.kind).ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (refusal != null) ...[
            // Canvas DecouvertSuppressionA: one red line, then the way out.
            Row(
              children: [
                Icon(KibuoIcons.warning, size: 18, color: KibuoColors.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.overdraftWouldGo(
                      refusal.account.name,
                      context.money(refusal.after),
                    ),
                    style: KibuoType.body.copyWith(
                      fontSize: 14,
                      color: KibuoColors.danger,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Material(
              color: KibuoColors.surface,
              borderRadius: BorderRadius.circular(KibuoTheme.radiusField),
              child: InkWell(
                borderRadius: BorderRadius.circular(KibuoTheme.radiusField),
                onTap: () => Navigator.of(context).pop(_DeleteChoice.authorize),
                child: SizedBox(
                  height: KibuoTheme.heightSecondary,
                  child: Center(
                    child: Text(
                      l.overdraftAllow,
                      style: KibuoType.buttonSmall.copyWith(
                        color: KibuoColors.accent,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            Text(switch (saved.kind) {
              EntryKind.expense => l.entryDeleteExpenseHelp(
                labels.account,
                amount,
              ),
              EntryKind.income => l.entryDeleteIncomeHelp(
                labels.account,
                amount,
              ),
              EntryKind.transfer => l.entryDeleteTransferHelp(
                labels.account,
                amount,
                labels.toAccount ?? '',
                context.money(saved.arrived!),
              ),
            }, style: KibuoType.help),
            const SizedBox(height: 16),
            KibuoButton(
              label: l.entryDeleteConfirm,
              kind: ButtonKind.danger,
              onPressed: () => Navigator.of(context).pop(_DeleteChoice.delete),
            ),
          ],
        ],
      ),
    );
    switch (choice) {
      case _DeleteChoice.delete:
        if (!mounted ||
            !await confirmWithCode(context, l.protectDeleteOperation)) {
          return;
        }
        await widget.data.transactions.delete(saved.id);
        if (mounted) Navigator.of(context).pop();
      case _DeleteChoice.authorize:
        if (!mounted) return;
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AccountFormScreen(
              accounts: widget.data.accounts,
              currencies: widget.data.currencies,
              account: refusal!.account,
              categories: widget.data.categories,
              transactions: widget.data.transactions,
            ),
          ),
        );
      case null:
        return;
    }
  }

  Future<void> _duplicate() async {
    await runEntry(context, widget.data, kind: _t!.kind, initial: _t);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final t = _t;
    final labels = _labels;
    if (t == null || labels == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final expense = t.kind == EntryKind.expense;
    final transfer = t.kind == EntryKind.transfer;
    final (:tint, :edge, :ink) = kindColors(t.kind);
    String money(Money m) => context.money(m);
    final date = t.date.toLocal();
    final dateText = DateFormat.yMMMMEEEEd(lang).format(date);
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextAction(label: l.currenciesEdit, onPressed: _edit),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
              border: Border.all(color: edge, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    OperationTile(kind: t.kind, labels: labels, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Its name, two lines at most: the whole note
                          // is below (owner, 12 December 2026).
                          Text(
                            labels.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: KibuoType.cardTitle,
                          ),
                          Text(switch (t.kind) {
                            EntryKind.expense => l.entryExpense,
                            EntryKind.income => l.entryIncome,
                            EntryKind.transfer => l.transferKind,
                          }, style: KibuoType.caption.copyWith(color: ink)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(signedTotal(context, t), style: KibuoType.bigAmount),
                // « Depuis M-Pesa → Vers Épargne » (canvas
                // OperationCarteTransfert).
                if (transfer) ...[
                  const SizedBox(height: 12),
                  _TransferRoute(
                    from: labels.account,
                    to: labels.toAccount ?? '',
                    background: edge.withValues(alpha: 0.35),
                    l: l,
                  ),
                ],
                if (t.rate != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: edge,
                      borderRadius: BorderRadius.circular(
                        KibuoTheme.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(KibuoIcons.lockSimple, size: 14),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            transfer
                                ? l.transferArrivedChip(
                                    money(t.arrived!),
                                    formatRate(t.rate!, lang),
                                  )
                                : (expense
                                      ? l.entryPaidChip
                                      : l.entryReceivedChip)(
                                    money(t.paid),
                                    formatRate(t.rate!, lang),
                                  ),
                            style: KibuoType.caption.copyWith(
                              color: KibuoColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: KibuoColors.surface,
            borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // A transfer's accounts are in its card.
                if (!transfer) ...[
                  EntryField(
                    icon: KibuoIcons.wallet,
                    label: l.entryAccount,
                    value: labels.account,
                    trailing: labels.accountCurrency,
                  ),
                  EntryField(
                    icon: KibuoIcons.tag,
                    label: l.entryCategory,
                    value: labels.categoryPath,
                  ),
                ],
                EntryField(
                  icon: KibuoIcons.calendarBlank,
                  label: l.entryDate,
                  value: dateText[0].toUpperCase() + dateText.substring(1),
                  trailing: DateFormat.Hm(lang).format(date),
                ),
                if (t.total.fees.minor > 0)
                  EntryField(
                    icon: KibuoIcons.receipt,
                    label: l.entryFees,
                    value: context.money(t.total.fees),
                  ),
              ],
            ),
          ),
          // Only looked at here; added and removed from « Modifier »
          // (owner, 15 November 2026).
          if (_attachments.isNotEmpty) ...[
            const SizedBox(height: 12),
            AttachmentsCard(
              items: _attachments,
              preview: widget.data.attachments.read,
              onOpen: (a) => viewAttachment(context, widget.data, a),
            ),
          ],
          if (t.note != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              decoration: BoxDecoration(
                color: KibuoColors.surface,
                borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.entryNote, style: KibuoType.caption),
                  const SizedBox(height: 4),
                  Text(
                    t.note!,
                    maxLines: _noteOpen ? null : 3,
                    overflow: _noteOpen ? null : TextOverflow.ellipsis,
                    style: KibuoType.body.copyWith(fontSize: 15),
                  ),
                  if (!_noteOpen && t.note!.length > 120)
                    TextAction(
                      label: l.entryReadNote,
                      onPressed: () => setState(() => _noteOpen = true),
                    )
                  else
                    const SizedBox(height: 8),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          // A debt's operation is changed and deleted with its debt
          // (PRODUCT: Dettes et créances).
          if (t.debtId case final debtId?) ...[
            HelpText(l.debtOpLocked),
            if (widget.data.debts case final debts?) ...[
              const SizedBox(height: 12),
              KibuoButton(
                label: l.debtSeeDebt,
                kind: ButtonKind.secondary,
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DebtScreen(
                        data: widget.data,
                        debts: debts,
                        id: debtId,
                      ),
                    ),
                  );
                  await _load();
                },
              ),
            ],
          ] else ...[
            KibuoButton(
              label: l.entryDuplicate,
              kind: ButtonKind.secondary,
              icon: KibuoIcons.copy,
              onPressed: _duplicate,
            ),
            // Under « Dupliquer », as a plain red action (owner, 15
            // November 2026; canvas OperationCarteTransfert).
            const SizedBox(height: 8),
            Center(
              child: TextAction(
                label: l.entryDeleteOperation,
                color: KibuoColors.danger,
                onPressed: _confirmDelete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Depuis M-Pesa → Vers Épargne », in a band of the card.
class _TransferRoute extends StatelessWidget {
  const _TransferRoute({
    required this.from,
    required this.to,
    required this.background,
    required this.l,
  });

  final String from;
  final String to;
  final Color background;
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    Widget side(String label, String name) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: KibuoType.caption.copyWith(color: KibuoColors.projectInk),
          ),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KibuoType.body.copyWith(
              fontWeight: FontWeight.w600,
              fontVariations: const [FontVariation.weight(600)],
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KibuoTheme.radiusPill),
      ),
      child: Row(
        children: [
          side(l.transferDepuis, from),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(
              KibuoIcons.arrowRight,
              size: 16,
              color: KibuoColors.projectInk,
            ),
          ),
          side(l.transferTo, to),
        ],
      ),
    );
  }
}

enum _DeleteChoice { delete, authorize }

/// A debt's operation changes only its account (one in the same currency)
/// and its date; the rest follows its debt.
class _DebtOperationSheet extends StatefulWidget {
  const _DebtOperationSheet({required this.data, required this.t});

  final EntryData data;
  final TransactionInfo t;

  @override
  State<_DebtOperationSheet> createState() => _DebtOperationSheetState();
}

class _DebtOperationSheetState extends State<_DebtOperationSheet> {
  List<AccountInfo> _accounts = const [];

  /// Every account with its balance, for the floor.
  List<AccountInfo> _all = const [];
  late String _account = widget.t.accountId;
  late DateTime _date = widget.t.date.toLocal();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await widget.data.accounts.accounts();
    final mine = all.where((a) => a.id == widget.t.accountId).firstOrNull;
    if (!mounted) return;
    setState(() {
      _all = all;
      _accounts = [
        for (final a in all)
          if (mine == null || a.currency == mine.currency) a,
      ];
    });
  }

  /// Moved to another account, the operation follows the floor, as in the
  /// entry (PRODUCT, 29 November 2026).
  OverdraftRefusal? get _refusal {
    final t = widget.t;
    final change = effectsOf(t)[t.accountId] ?? 0;
    return checkOverdraft(
      accounts: _all,
      after: {_account: change},
      date: _date.toUtc(),
      before: effectsOf(t),
      beforeDate: t.date,
    );
  }

  /// The time alone: the clock (PRODUCT, 29 November 2026). A saved
  /// operation never moves into the future.
  Future<void> _pickTime() async {
    final time = await showKibuoClock(context, TimeOfDay.fromDateTime(_date));
    if (time == null || !mounted) return;
    final now = DateTime.now();
    final picked = DateTime(
      _date.year,
      _date.month,
      _date.day,
      time.hour,
      time.minute,
    );
    setState(() => _date = picked.isAfter(now) ? now : picked);
  }

  Future<void> _pickAccount() async {
    final picked = await pickAccount(
      context,
      accounts: _accounts,
      current: _account,
    );
    if (picked != null) setState(() => _account = picked.id);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(
        () => _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        ),
      );
    }
  }

  Future<void> _save() async {
    final t = widget.t;
    await widget.data.transactions.update(
      t.id,
      kind: t.kind,
      accountId: _account,
      categoryId: t.categoryId!,
      paid: t.paid,
      fees: t.total.fees.minor,
      date: _date,
      rate: t.rate,
      rateTyped: t.rateTyped,
      note: t.note,
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name =
        _accounts.where((a) => a.id == _account).firstOrNull?.name ?? '';
    final refusal = _refusal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: l.entryAccount,
              value: name,
              onTap: _pickAccount,
            ),
            SettingsRow(
              label: l.entryDate,
              value: DateFormat.yMMMd(lang).format(_date),
              onTap: _pickDate,
            ),
            SettingsRow(
              label: l.entryTime,
              value: DateFormat.Hm(lang).format(_date),
              onTap: _pickTime,
            ),
          ],
        ),
        if (refusal case final refusal?) ...[
          const SizedBox(height: 8),
          RefusalLine(
            text: refusal.account.id == _account
                ? l.overdraftAvailable(
                    context.money(refusal.available),
                    refusal.account.name,
                  )
                : l.overdraftWouldGo(
                    refusal.account.name,
                    context.money(refusal.after),
                  ),
          ),
        ],
        const SizedBox(height: 8),
        HelpText(l.debtOpLocked),
        const SizedBox(height: 16),
        KibuoButton(
          label: l.entrySave,
          onPressed: refusal == null ? _save : null,
        ),
      ],
    );
  }
}
