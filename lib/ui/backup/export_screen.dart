import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kibuo/data/export_source.dart';
import 'package:kibuo/domain/export/csv_export.dart';
import 'package:kibuo/domain/transactions/budget_period.dart';
import 'package:kibuo/domain/usage/usage_event.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/categories/category_labels.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/choice_menu.dart';
import 'package:kibuo/ui/kit/form_top_bar.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/kit/toast.dart';
import 'package:kibuo/ui/month_start.dart';
import 'package:kibuo/ui/overview/overview_labels.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/usage/usage_measure.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands the file [name], holding [text], to the phone's share menu; true
/// once an app was chosen.
typedef ShareExport = Future<bool> Function(String name, String text);

/// Writes the file where only kibuo reads, opens the phone's share menu,
/// then deletes kibuo's copy: the menu has already taken its own.
Future<bool> shareExport(String name, String text) async {
  final folder = Directory('${(await getTemporaryDirectory()).path}/export');
  await folder.create(recursive: true);
  try {
    final file = File('${folder.path}/$name');
    await file.writeAsBytes(utf8.encode(text));
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'text/csv')]),
    );
    return result.status == ShareResultStatus.success;
  } finally {
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}

/// Plus › Sauvegarde › Exporter en CSV (canvas ExportCSV; PRODUCT: Export
/// CSV, 29 November 2026): the period with its number of operations, the
/// accounts, the drafts and the notes, then « Exporter 38 opérations »,
/// which hands the file to the phone's share menu. No code asked: an
/// export erases nothing.
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.source,
    this.now = DateTime.now,
    this.share = shareExport,
  });

  final ExportSource source;
  final DateTime Function() now;
  final ShareExport share;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  ExportBook? _book;
  ExportPeriod _period = ExportPeriod.month;

  /// « Choisir… »: as the Aperçu's first custom period, from the 1st two
  /// months back to today.
  late TimeSpan _custom = () {
    final now = widget.now();
    return TimeSpan.days(
      DateTime(now.year, now.month - 2),
      DateTime(now.year, now.month, now.day),
    );
  }();

  /// None chosen: all of them.
  final Set<String> _chosen = {};
  bool _drafts = false;
  bool _notes = true;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    widget.source.read().then((book) {
      if (mounted) setState(() => _book = book);
    });
  }

  DateTime get _today {
    final now = widget.now();
    return DateTime(now.year, now.month, now.day);
  }

  List<ExportLine> _lines(
    ExportBook book,
    ExportPeriod period, {
    Set<String>? chosen,
  }) => exportLines(
    accounts: book.accounts,
    operations: book.operations,
    span: exportSpan(
      period,
      now: widget.now(),
      startDay: monthStartChoice.value,
      custom: _custom,
    ),
    chosen: chosen ?? _chosen,
    drafts: _drafts,
  );

  /// « Montant en CDF », the types and the status, in the app's language.
  CsvWords _words(AppLocalizations l, String main) => CsvWords(
    date: l.csvDate,
    time: l.csvTime,
    type: l.csvType,
    account: l.csvAccount,
    category: l.csvCategory,
    subcategory: l.csvSubcategory,
    amount: l.csvAmount,
    currency: l.csvCurrency,
    fees: l.csvFees,
    otherAccount: l.csvOtherAccount,
    amountInMain: l.csvAmountIn(main),
    note: l.csvNote,
    status: l.csvStatus,
    expense: l.csvExpense,
    income: l.csvIncome,
    transfer: l.csvTransfer,
    opening: l.csvOpening,
    draft: l.csvDraft,
  );

  /// A category and its parent: « Communication » and « Internet ».
  ({String name, String? sub})? _category(
    AppLocalizations l,
    ExportBook book,
    String id,
  ) {
    final c = book.categories[id];
    if (c == null) return null;
    final parent = c.parentId == null ? null : book.categories[c.parentId];
    return parent == null
        ? (name: categoryName(l, c), sub: null)
        : (name: categoryName(l, parent), sub: categoryName(l, c));
  }

  Future<void> _export(ExportBook book) async {
    final l = AppLocalizations.of(context);
    final lines = _lines(book, _period);
    final count = operationCount(lines);
    final text = exportCsv(
      lines,
      style: CsvStyle.of(Localizations.localeOf(context).languageCode),
      words: _words(l, book.main.code),
      main: book.main,
      currency: book.currency,
      rateFor: (code) => book.rates[code],
      category: (id) => _category(l, book, id),
      notes: _notes,
      drafts: _drafts,
    );
    setState(() => _sharing = true);
    bool shared;
    try {
      shared = await widget.share(exportFileName(widget.now()), text);
    } on Object {
      if (mounted) {
        setState(() => _sharing = false);
        showKibuoToast(context, l.exportFailed);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _sharing = false);
    // The menu closed without an app: the screen stays as it was.
    if (!shared) return;
    usage.track(UsageEvent.exported);
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).pop();
    // The app chosen comes in front: the message waits for kibuo to be back,
    // or it would be gone unseen (seen on the emulator, 29 November 2026).
    void done() {
      if (overlay.mounted) showKibuoToastOn(overlay, l.exportDone(count));
    }

    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      done();
    } else {
      late final AppLifecycleListener back;
      back = AppLifecycleListener(
        onResume: () {
          back.dispose();
          done();
        },
      );
    }
  }

  Future<void> _pickFirst() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _custom.start,
      firstDate: DateTime(2000),
      lastDate: _custom.lastDay,
    );
    if (day == null || !mounted) return;
    setState(() => _custom = TimeSpan.days(day, _custom.lastDay));
  }

  Future<void> _pickLast() async {
    final today = _today;
    final day = await showDatePicker(
      context: context,
      initialDate: _custom.lastDay.isAfter(today) ? today : _custom.lastDay,
      firstDate: _custom.start,
      lastDate: today,
    );
    if (day == null || !mounted) return;
    setState(() => _custom = TimeSpan.days(_custom.start, day));
  }

  /// The « Comptes » sheet: as the Opérations list's account filter, each
  /// account with its operations over the period, several at once, the
  /// archived ones last; « Tous les comptes » chooses them all and closes.
  Future<void> _pickAccounts(ExportBook book) => showKibuoSheet<void>(
    context,
    title: AppLocalizations.of(context).exportAccounts,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) {
        final l = AppLocalizations.of(context);
        final lines = _lines(book, _period, chosen: const {});
        final counts = <String, Set<String>>{};
        for (final line in lines) {
          if (line.operation case final id?) {
            (counts[line.account.id] ??= {}).add(id);
          }
        }
        void toggle(String id) {
          setState(
            () => _chosen.contains(id) ? _chosen.remove(id) : _chosen.add(id),
          );
          setSheet(() {});
        }

        ChoiceRow row(ExportAccount a, {bool divided = false}) => ChoiceRow(
          label: a.name,
          count: counts[a.id]?.length ?? 0,
          selected: _chosen.contains(a.id),
          divided: divided,
          onTap: () => toggle(a.id),
        );
        final active = [
          for (final a in book.accounts)
            if (!a.archived) a,
        ];
        final archived = [
          for (final a in book.accounts)
            if (a.archived) a,
        ];
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: KibuoColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChoiceRow(
                label: l.exportAllAccounts,
                count: operationCount(lines),
                selected: _chosen.isEmpty,
                onTap: () {
                  setState(_chosen.clear);
                  Navigator.of(context).pop();
                },
              ),
              for (final (i, a) in active.indexed) row(a, divided: i == 0),
              if (archived.isNotEmpty) ...[
                ChoiceGroupTitle(l.exportArchived, divided: true),
                for (final a in archived) row(a),
              ],
            ],
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final book = _book;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FormTopBar(title: l.exportTitle, cancel: l.cancel),
            if (book != null) ...[
              Expanded(child: _choices(context, book)),
              BottomAction(
                child: Builder(
                  builder: (context) {
                    final count = operationCount(_lines(book, _period));
                    return KibuoButton(
                      label: l.exportButton(count),
                      onPressed: count == 0 || _sharing
                          ? null
                          : () => _export(book),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _choices(BuildContext context, ExportBook book) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final named = BudgetPeriod.containing(
      _today,
      startDay: monthStartChoice.value,
    ).month;
    String help(ExportPeriod period, String? before) {
      final count = l.exportOperations(operationCount(_lines(book, period)));
      return before == null ? count : '$before · $count';
    }

    final everything = _lines(book, ExportPeriod.all);
    final first = everything.isEmpty ? null : everything.first.at;
    final chosen = [
      for (final a in book.accounts)
        if (_chosen.contains(a.id)) a.name,
    ];
    const gap = SizedBox(height: 14);
    // The title's own 8, and 6 more: 14 to its card (canvas ExportCSV).
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SectionTitle(text),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        title(l.exportPeriod),
        SettingsCard(
          children: [
            RadioRow(
              label: l.exportAll,
              help: help(
                ExportPeriod.all,
                first == null
                    ? null
                    : l.exportSince(
                        withFirst(
                          DateFormat.yMMMMd(lang).format(first),
                          first,
                          lang,
                        ),
                      ),
              ),
              on: _period == ExportPeriod.all,
              onTap: () => setState(() => _period = ExportPeriod.all),
            ),
            RadioRow(
              label: l.exportThisYear,
              help: help(ExportPeriod.year, '${named.year}'),
              on: _period == ExportPeriod.year,
              onTap: () => setState(() => _period = ExportPeriod.year),
            ),
            RadioRow(
              label: l.exportThisMonth,
              help: help(
                ExportPeriod.month,
                capitalized(DateFormat.MMMM(lang).format(named)),
              ),
              on: _period == ExportPeriod.month,
              onTap: () => setState(() => _period = ExportPeriod.month),
            ),
            RadioRow(
              label: l.exportChoose,
              help: _period == ExportPeriod.custom
                  ? help(ExportPeriod.custom, null)
                  : null,
              on: _period == ExportPeriod.custom,
              onTap: () => setState(() => _period = ExportPeriod.custom),
            ),
          ],
        ),
        // « Du » and « Au », as the Aperçu's custom period (PRODUCT).
        if (_period == ExportPeriod.custom) ...[
          const SizedBox(height: 12),
          SettingsCard(
            children: [
              SettingsRow(
                label: l.overviewFrom,
                value: shortDay(_custom.start, lang),
                onTap: _pickFirst,
              ),
              SettingsRow(
                label: l.overviewTo,
                value: shortDay(_custom.lastDay, lang),
                onTap: _pickLast,
              ),
            ],
          ),
        ],
        gap,
        title(l.exportAccounts),
        SettingsCard(
          children: [
            _AccountsRow(
              title: chosen.isEmpty ? l.exportAllAccounts : chosen.join(', '),
              help: chosen.isEmpty
                  ? l.exportAccountsCount(book.accounts.length)
                  : l.exportAccountsOf(chosen.length, book.accounts.length),
              onTap: () => _pickAccounts(book),
            ),
          ],
        ),
        gap,
        title(l.exportInclude),
        SettingsCard(
          children: [
            _SwitchLine(
              label: l.exportDrafts,
              help: l.exportDraftsHelp,
              value: _drafts,
              onChanged: (on) => setState(() => _drafts = on),
            ),
            _SwitchLine(
              label: l.exportNotes,
              help: l.exportNotesHelp,
              value: _notes,
              onChanged: (on) => setState(() => _notes = on),
            ),
          ],
        ),
        gap,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            l.exportInfo,
            style: KibuoType.caption.copyWith(height: 17 / 12),
          ),
        ),
      ],
    );
  }
}

/// « Tous les comptes · 8 comptes › » (canvas ExportCSV): the accounts
/// exported, how many of how many, and the sheet to choose them.
class _AccountsRow extends StatelessWidget {
  const _AccountsRow({
    required this.title,
    required this.help,
    required this.onTap,
  });

  final String title;
  final String help;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () {
      Haptics.tap();
      onTap();
    },
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KibuoType.rowLabel,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    help,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KibuoType.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(
              KibuoIcons.caretRight,
              size: 16,
              color: KibuoColors.inkMuted,
            ),
          ],
        ),
      ),
    ),
  );
}

/// « Les brouillons », « Les notes »: a switch, its name at 600 and a line
/// under it (canvas ExportCSV).
class _SwitchLine extends StatelessWidget {
  const _SwitchLine({
    required this.label,
    required this.help,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: SwitchRow(
      value: value,
      onChanged: onChanged,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KibuoType.rowLabel.weight(600)),
          const SizedBox(height: 1),
          Text(help, style: KibuoType.caption),
        ],
      ),
    ),
  );
}
