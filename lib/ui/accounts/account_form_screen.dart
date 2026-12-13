import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/currency.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/l10n/currency_name_phrase.dart';
import 'package:kibuo/ui/accounts/account_type_screen.dart';
import 'package:kibuo/ui/accounts/account_types.dart';
import 'package:kibuo/ui/accounts/account_types_screen.dart';
import 'package:kibuo/ui/categories/category_labels.dart';
import 'package:kibuo/ui/device_country.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/fields.dart';
import 'package:kibuo/ui/kit/fitting.dart';
import 'package:kibuo/ui/kit/form_top_bar.dart';
import 'package:kibuo/ui/kit/icon_tile.dart';
import 'package:kibuo/ui/kit/keypad.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/lock/protect_sheet.dart';
import 'package:kibuo/ui/money/money_format.dart';
import 'package:kibuo/ui/settings/currency_screens.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';
import 'package:kibuo/ui/transactions/entry_sheets.dart';

/// « Nouveau compte » (canvas: CompteNouveau): type, name, starting balance
/// with its currency on the right, and the balance's date. For [account],
/// « Modifier le compte » (CompteModifA): type and name only, the starting
/// balance being set once; then « Archiver le compte ». Pops true when
/// something changed.
class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({
    super.key,
    required this.accounts,
    required this.currencies,
    this.account,
    this.categories,
    this.transactions,
    this.intro,
    this.action,
    this.onCreated,
    this.below,
    this.setup = false,
  });

  /// The first launch's step 3 (canvas Lancement3, Lancement3Decouvert):
  /// [intro] in place of the top bar, no balance date (today), [action] on
  /// the button, and [onCreated] instead of closing.
  final Widget? intro;
  final String? action;
  final ValueChanged<String>? onCreated;

  /// Under the form, before its button: the first launch's « Autres
  /// comptes » (canvas LancementComptesB).
  final Widget? below;

  /// An account made during the first launch, in its own page (canvas
  /// LancementComptesBPage): as at step 3, no balance date, it starts today,
  /// and no « Gérer ».
  final bool setup;

  bool get _firstLaunch => intro != null;

  /// No balance date nor « Gérer »: step 3 and the accounts made with it.
  bool get _startsToday => _firstLaunch || setup;

  final AccountRepository accounts;
  final CurrencyRepository currencies;

  /// Where a corrected balance's difference goes (PRODUCT: Régularisation);
  /// without them, « Solde actuel » isn't offered.
  final CategoryRepository? categories;
  final TransactionRepository? transactions;
  final AccountInfo? account;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  late final _name = TextEditingController(text: widget.account?.name ?? '');
  late AccountType _type = widget.account?.type ?? AccountType.mobile;
  List<CustomAccountType> _custom = const [];
  CurrencyInfo? _currency;
  String _typed = '';

  /// A starting balance below zero, with the overdraft only (PRODUCT).
  bool _openingNegative = false;
  DateTime _date = _today();
  bool _keypad = false;
  final _openingKey = GlobalKey();

  // The overdraft (PRODUCT): off at creation; the limit is typed on the
  // same keypad as the starting balance.
  late bool _overdraft = widget.account?.overdraft.allowed ?? false;
  String _limit = '';
  _Typing _typing = _Typing.opening;

  /// The value the keypad opened on, shown selected: the first key
  /// replaces it (PRODUCT, 27 November 2026).
  bool _selected = false;
  bool get _typingLimit => _typing == _Typing.limit;

  // « Solde actuel » (canvas RegulFormA): today's balance, typed again.
  String _current = '';
  bool _currentNegative = false;
  final _currentKey = GlobalKey();

  // The rate under the balance, for a currency other than the main one
  // (PRODUCT: Premier lancement qui accompagne, 30 November and 2 December
  // 2026): « 1 $ = … FC », kept as the currency's rate when the account is
  // made; the latest one already there, which a key replaces.
  CurrencyInfo? _main;
  String _rate = '';
  String _rateGiven = '';
  (String, String)? _rateWay;
  final _rateKey = GlobalKey();

  final _nameKey = GlobalKey();
  final _limitKey = GlobalKey();
  bool _named = true;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day);
  }

  bool get _editing => widget.account != null;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final custom = await widget.accounts.types();
    final account = widget.account;
    final code =
        account?.currency ??
        await widget.currencies.primaryCurrency() ??
        defaultPrimaryCurrency(await deviceCountry());
    final currency = await widget.currencies.currency(code);
    final mainCode = await widget.currencies.primaryCurrency();
    final main = mainCode == null
        ? null
        : await widget.currencies.currency(mainCode);
    if (!mounted) return;
    final limit = account?.overdraft.limit;
    setState(() {
      _custom = custom;
      _currency = currency;
      _main = main;
      if (account != null) {
        _current = typedFrom(account.balance, currency);
        _currentNegative = account.balance.minor < 0;
      }
      if (limit != null && limit > 0) {
        _limit = typedFrom(Money(limit, currency.code), currency);
      }
    });
    await _loadRate();
  }

  /// Whether the balance's currency asks for its rate: a new account in a
  /// currency other than the main one.
  bool get _asksRate =>
      !_editing &&
      _main != null &&
      _currency != null &&
      _currency!.code != _main!.code;

  /// The way « 1 $ = … FC » is typed for this currency, and its latest rate
  /// already given, typed as the keypad would.
  Future<void> _loadRate() async {
    final main = _main;
    final currency = _currency;
    if (!_asksRate || main == null || currency == null) {
      setState(() {
        _rateWay = null;
        _rate = _rateGiven = '';
      });
      return;
    }
    final (base, quote) = rateDirection(main: main, other: currency);
    final latest = await widget.currencies.latestRate(base, quote);
    final given = latest == null
        ? ''
        : latest.rate.toward(base, quote).value.toString().replaceAll('.', ',');
    if (!mounted) return;
    setState(() {
      _rateWay = (base, quote);
      _rate = _rateGiven = given;
    });
  }

  /// The rate typed under the balance, kept as the currency's from now on,
  /// as in Réglages › Devises; nothing when left empty or as it was.
  Future<void> _saveRate() async {
    final way = _rateWay;
    if (!_asksRate || way == null || _rate == _rateGiven) return;
    final value = RateValue.tryParse(_rate);
    if (value == null || value.units == BigInt.zero) return;
    await widget.currencies.setRate(way.$1, way.$2, value);
  }

  /// A rate typed on the keypad, as in the rate sheet: one comma, twelve
  /// digits at most.
  static String _typeRate(String was, String k) {
    if (k == ',') {
      return was.contains(',') ? was : (was.isEmpty ? '0,' : '$was,');
    }
    if (was.replaceAll(',', '').length >= 12) return was;
    return was == '0' ? k : '$was$k';
  }

  String get _lang => Localizations.localeOf(context).languageCode;

  void _key(String k) => setState(() {
    final c = _currency;
    if (c == null) return;
    // The keypad shows « , » with cents, « 000 » without (PRODUCT).
    final decimals = c.usesDecimals ? c.digits : 0;
    String typed(String was) =>
        typeKey(_selected ? '' : was, k, decimals: decimals);
    switch (_typing) {
      case _Typing.opening:
        _typed = typed(_typed);
      case _Typing.limit:
        _limit = typed(_limit);
      case _Typing.current:
        _current = typed(_current);
      case _Typing.rate:
        _rate = _typeRate(_selected ? '' : _rate, k);
    }
    _selected = false;
  });

  void _delete() => setState(() {
    switch (_typing) {
      case _Typing.opening:
        _typed = eraseKey(_typed, selected: _selected);
      case _Typing.limit:
        _limit = eraseKey(_limit, selected: _selected);
      case _Typing.current:
        _current = eraseKey(_current, selected: _selected);
      case _Typing.rate:
        _rate = eraseKey(_rate, selected: _selected);
    }
    _selected = false;
  });

  /// A double touch or a long press on [typing]: its whole value selected
  /// again, the keypad open on it.
  void _select(_Typing typing) {
    _openKeypad(typing);
    setState(() {
      _selected = switch (typing) {
        _Typing.opening => _typed,
        _Typing.limit => _limit,
        _Typing.current => _current,
        _Typing.rate => _rate,
      }.isNotEmpty;
    });
  }

  /// Opens Kibuo's keypad on one of the form's values.
  void _openKeypad(_Typing typing) {
    // Touched again while typing it: kept, the keys follow on.
    if (_keypad && _typing == typing) {
      setState(() => _selected = false);
      return;
    }
    // The phone's keyboard gives way to Kibuo's.
    FocusScope.of(context).unfocus();
    setState(() {
      _keypad = true;
      _typing = typing;
      _selected = switch (typing) {
        _Typing.opening => _typed,
        _Typing.limit => _limit,
        _Typing.current => _current,
        _Typing.rate => _rate,
      }.isNotEmpty;
    });
    revealAboveKeypad(switch (typing) {
      _Typing.opening => _openingKey,
      _Typing.limit => _limitKey,
      _Typing.current => _currentKey,
      _Typing.rate => _rateKey,
    });
  }

  bool get _offersCurrent =>
      _editing && widget.categories != null && widget.transactions != null;

  /// The balance typed in « Solde actuel », with its sign.
  Money? get _currentTyped {
    final c = _currency;
    if (!_offersCurrent || c == null) return null;
    final m = typedMoney(_current, c);
    return _currentNegative ? Money(-m.minor, m.currency) : m;
  }

  /// The difference to add, or zero when the balance is unchanged.
  int get _difference {
    final typed = _currentTyped;
    return typed == null ? 0 : typed.minor - widget.account!.balance.minor;
  }

  /// A typed balance below the floor the form's overdraft allows.
  bool get _currentRefused {
    final typed = _currentTyped;
    return typed != null &&
        _difference < 0 &&
        !_overdraftChoice.allows(typed.minor);
  }

  Overdraft get _overdraftChoice {
    final limit = typedMoney(_limit, _currency!).minor;
    return Overdraft(allowed: _overdraft, limit: limit == 0 ? null : limit);
  }

  /// « 1 200,5 » as the field shows it.
  String _shown() {
    final numbers = NumberFormat.decimalPattern(_lang);
    final parts = _typed.split(',');
    final whole = parts[0].isEmpty
        ? ''
        : numbers.format(int.parse(parts[0])).replaceAll(' ', ' ');
    return parts.length == 2
        ? '$whole${numbers.symbols.DECIMAL_SEP}${parts[1]}'
        : whole;
  }

  Money get _opening {
    final c = _currency!;
    final typed = _typed.isEmpty ? '0' : _typed.replaceAll(',', '.');
    final m = Money.fromMajor(typed.endsWith('.') ? '${typed}0' : typed, c);
    return _openingNegative ? Money(-m.minor, m.currency) : m;
  }

  /// A negative starting balance past the overdraft's limit.
  bool get _openingRefused =>
      !_editing &&
      _currency != null &&
      _opening.minor < 0 &&
      !_overdraftChoice.allows(_opening.minor);

  Future<void> _pickCurrency() async {
    final l = AppLocalizations.of(context);
    final mine = await widget.currencies.currencyCodes();
    final country = await deviceCountry();
    if (!mounted) return;
    final code = await pickCurrency(
      context,
      title: l.currencyPickerTitle,
      current: _currency?.code,
      country: country,
      yoursFirst: mine,
      onlyYours: true,
    );
    if (code == null) return;
    final currency = await widget.currencies.currency(code);
    if (mounted) {
      setState(() {
        _currency = currency;
        _typed = '';
      });
      await _loadRate();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.toLocal(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(
        () => _date = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _manageTypes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AccountTypesScreen(accounts: widget.accounts),
      ),
    );
    final custom = await widget.accounts.types();
    if (!mounted) return;
    setState(() {
      _custom = custom;
      // The type chosen here was removed: back to the first one.
      if (!AccountType.provided.contains(_type) &&
          !custom.any((c) => c.type == _type)) {
        _type = AccountType.provided.first;
      }
    });
  }

  Future<void> _newType() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AccountTypeScreen(accounts: widget.accounts),
      ),
    );
    if (id == null) return;
    final custom = await widget.accounts.types();
    if (mounted) {
      setState(() {
        _custom = custom;
        _type = AccountType.custom(id);
      });
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _named = false);
      showMissing(_nameKey);
      return;
    }
    final account = widget.account;
    if (account == null) {
      final id = await widget.accounts.create(
        name: _name.text,
        type: _type,
        opening: _opening,
        openingDate: _date,
        overdraft: _overdraftChoice,
      );
      await _saveRate();
      if (widget.onCreated case final created?) {
        created(id);
        return;
      }
    } else {
      // A new balance: the difference becomes an operation, confirmed in a
      // sheet; closing it saves nothing (PRODUCT: Régularisation).
      final difference = _difference;
      if (difference != 0 && !await _confirmAdjustment(difference)) return;
      if (!mounted) return;
      // Correcting a balance or changing the overdraft are important
      // actions: the code when they ask for it (PRODUCT).
      final l = AppLocalizations.of(context);
      final before = account.overdraft;
      final after = _overdraftChoice;
      final overdraftChanged =
          before.allowed != after.allowed ||
          (after.allowed && (before.limit ?? 0) != (after.limit ?? 0));
      if (difference != 0 &&
          !await confirmWithCode(context, l.protectAdjust(account.name))) {
        return;
      }
      if (!mounted) return;
      if (overdraftChanged &&
          !await confirmWithCode(context, l.protectOverdraft(account.name))) {
        return;
      }
      if (!mounted) return;
      await widget.accounts.update(
        account.id,
        name: _name.text,
        type: _type,
        overdraft: _overdraftChoice,
      );
      if (difference != 0) await _addAdjustment(difference);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  CategoryInfo? _adjustCategory;

  /// The regularisation's note as rewritten in its sheet; none kept, the
  /// proposed « Solde corrigé : … » (PRODUCT, 29 November 2026).
  String? _adjustNote;

  Future<bool> _confirmAdjustment(int difference) async {
    final kind = difference < 0 ? CategoryKind.out : CategoryKind.into;
    final categories = await widget.categories!.categories(kind);
    if (!mounted) return false;
    final account = widget.account!;
    final currency = _currency!;
    String money(int minor) =>
        formatMoney(Money(minor, currency.code), currency, _lang);
    final id = adjustmentCategoryId(kind);
    _adjustCategory = categories.where((c) => c.id == id).firstOrNull;
    _adjustNote = null;
    final go = await showKibuoSheet<bool>(
      context,
      title: AppLocalizations.of(context).adjustTitle(account.name),
      builder: (context) => _AdjustSheet(
        before: money(account.balance.minor),
        after: money(_currentTyped!.minor),
        amount: money(difference.abs()),
        kind: kind,
        categories: categories,
        initial: _adjustCategory,
        onCategory: (c) => _adjustCategory = c,
        note: AppLocalizations.of(
          context,
        ).adjustNote(money(account.balance.minor), money(_currentTyped!.minor)),
        onNote: (n) => _adjustNote = n,
      ),
    );
    return (go ?? false) && _adjustCategory != null;
  }

  Future<void> _addAdjustment(int difference) async {
    final account = widget.account!;
    final currency = _currency!;
    String money(int minor) =>
        formatMoney(Money(minor, currency.code), currency, _lang);
    await widget.transactions!.create(
      kind: difference < 0 ? EntryKind.expense : EntryKind.income,
      accountId: account.id,
      categoryId: _adjustCategory!.id,
      paid: Money(difference.abs(), currency.code),
      fees: 0,
      date: DateTime.now(),
      note: _adjustNote?.trim().isNotEmpty ?? false
          ? _adjustNote!.trim()
          : AppLocalizations.of(context).adjustNote(
              money(account.balance.minor),
              money(_currentTyped!.minor),
            ),
    );
  }

  /// « Archiver M-Pesa ? » (canvas ConfirmArchive), then the code when
  /// important actions ask for it.
  Future<void> _archive() async {
    final l = AppLocalizations.of(context);
    final account = widget.account!;
    final labels = AccountTypeLabels(l, _custom);
    final sure = await confirmRemoval(
      context,
      title: l.confirmArchiveTitle(account.name),
      summary: RemovalSummary(
        leading: _TypeTile(icon: labels.icon(account.type)),
        title: account.name,
        subtitle: '${labels.name(account.type)} · ${account.currency}',
        trailing: formatMoney(
          account.balance,
          currencyOf(account.currency),
          _lang,
        ),
      ),
      text: l.confirmArchiveHelp(account.name),
      action: l.confirmArchiveAction,
    );
    if (!sure || !mounted) return;
    if (!await confirmWithCode(context, l.protectArchive(account.name))) {
      return;
    }
    await widget.accounts.archive(account.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  String _dateText(AppLocalizations l) {
    final day = DateFormat.MMMMd(_lang).format(_date);
    if (_date == _today()) return l.accountToday(day);
    return DateFormat.yMMMMd(_lang).format(_date);
  }

  /// « Autoriser le découvert » and, once on, « Jusqu'à » in the same card
  /// (canvas DecouvertA).
  Widget _overdraftCard(AppLocalizations l, CurrencyInfo currency) {
    return Container(
      decoration: BoxDecoration(
        color: KibuoColors.surface,
        borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSwitch(
            label: l.overdraftAllow,
            help: l.overdraftAllowHelp,
            value: _overdraft,
            onChanged: (on) => setState(() {
              _overdraft = on;
              if (!on) _openingNegative = false;
              if (!on && _typingLimit) _keypad = false;
            }),
          ),
          if (_overdraft) ...[
            Divider(height: 1, color: KibuoColors.background),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: ValueField(
                key: _limitKey,
                label: l.overdraftUpTo,
                value: shownTyped(context, _limit),
                placeholder: l.overdraftNoLimit,
                unit: currency.code,
                fill: KibuoColors.background,
                focused: _keypad && _typingLimit,
                selected: _keypad && _typingLimit && _selected,
                onTap: () => _openKeypad(_Typing.limit),
                onSelect: () => _select(_Typing.limit),
                note: l.overdraftNoLimitHelp,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Turning the overdraft off on an account already below zero is allowed,
  /// with a warning (canvas DecouvertSousZero).
  List<Widget> _belowZeroWarning(AppLocalizations l) {
    final account = widget.account;
    if (_overdraft || account == null || account.balance.minor >= 0) {
      return const [];
    }
    final balance = formatMoney(
      account.balance,
      currencyOf(account.currency),
      _lang,
    );
    return [
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: KibuoColors.warningTint,
          borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
        ),
        child: Text(
          l.overdraftBelowZero(account.name, balance),
          style: KibuoType.help.copyWith(color: KibuoColors.warningInk),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = AccountTypeLabels(l, _custom);
    final currency = _currency;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!widget._firstLaunch)
              FormTopBar(
                title: _editing ? l.accountEditTitle : l.accountNewTitle,
                cancel: l.cancel,
              ),
            Expanded(
              child: ListView(
                padding: widget._firstLaunch
                    ? const EdgeInsets.fromLTRB(24, 32, 24, 24)
                    : const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  if (widget.intro case final intro?) ...[
                    intro,
                    const SizedBox(height: 18),
                  ],
                  // « Gérer » where types are met (PRODUCT); never in the
                  // first launch, before there is anything to manage.
                  FieldLabel(
                    l.accountTypeLabel,
                    action: widget._startsToday ? null : l.typesManage,
                    onAction: _manageTypes,
                  ),
                  _TypeGrid(
                    labels: labels,
                    chosen: _type,
                    onPick: (t) => setState(() => _type = t),
                  ),
                  const SizedBox(height: 8),
                  KibuoButton(
                    label: l.accountTypeCreate,
                    kind: ButtonKind.create,
                    onPressed: _newType,
                  ),
                  const SizedBox(height: 16),
                  KibuoTextField(
                    key: _nameKey,
                    label: l.accountName,
                    hint: l.accountNameHint,
                    controller: _name,
                    onChanged: (_) {
                      if (!_named) setState(() {});
                    },
                    onFocus: () {
                      if (_keypad) setState(() => _keypad = false);
                    },
                    missing: !_named && _name.text.trim().isEmpty,
                  ),
                  if (_offersCurrent && currency != null) ...[
                    const SizedBox(height: 16),
                    ValueField(
                      key: _currentKey,
                      label: l.accountCurrentBalance,
                      value:
                          '${_currentNegative ? '−' : ''}'
                          '${shownTyped(context, _current)}',
                      unit: currency.code,
                      focused: _keypad && _typing == _Typing.current,
                      selected:
                          _keypad && _typing == _Typing.current && _selected,
                      onTap: () => _openKeypad(_Typing.current),
                      onSelect: () => _select(_Typing.current),
                      // While typing it with overdraft allowed, how to make
                      // it negative (canvas SigneD); nothing about it
                      // otherwise.
                      note: _currentRefused
                          ? null
                          : _keypad && _typing == _Typing.current && _overdraft
                          ? l.accountMinusHint
                          : l.accountCurrentHelp(
                              formatMoney(
                                widget.account!.balance,
                                currency,
                                _lang,
                              ),
                            ),
                    ),
                    if (_currentRefused) ...[
                      const SizedBox(height: 4),
                      RefusalLine(
                        text: l.overdraftWouldGo(
                          widget.account!.name,
                          formatMoney(_currentTyped!, currency, _lang),
                        ),
                        action: l.overdraftAuthorize,
                        onAction: () => setState(() => _overdraft = true),
                      ),
                    ],
                  ],
                  // The starting balance and its currency are set once.
                  if (!_editing && currency != null) ...[
                    const SizedBox(height: 16),
                    ValueField(
                      key: _openingKey,
                      label: l.accountOpening,
                      value: '${_openingNegative ? '−' : ''}${_shown()}',
                      unit: currency.code,
                      onUnitTap: _pickCurrency,
                      focused: _keypad && _typing == _Typing.opening,
                      selected:
                          _keypad && _typing == _Typing.opening && _selected,
                      onTap: () => _openKeypad(_Typing.opening),
                      onSelect: () => _select(_Typing.opening),
                      note: l.accountCurrencyNote(
                        currencyName(context, currency),
                        currency.code,
                      ),
                    ),
                    // With the overdraft, how to make it negative (canvas
                    // Lancement3Decouvert).
                    if (_overdraft) ...[
                      const SizedBox(height: 2),
                      HelpText(l.accountMinusHint),
                    ],
                    if (_openingRefused) ...[
                      const SizedBox(height: 4),
                      RefusalLine(
                        text: l.overdraftWouldGo(
                          _name.text.trim().isEmpty
                              ? l.accountOpening
                              : _name.text.trim(),
                          formatMoney(_opening, currency, _lang),
                        ),
                      ),
                    ],
                    // Its rate, when its currency is not the main one.
                    if (_rateWay case (final base, final quote)
                        when _asksRate) ...[
                      const SizedBox(height: 16),
                      ValueField(
                        key: _rateKey,
                        label: l.rateSheetTitle(
                          currencyNameAfterOf(
                            _lang,
                            currencyName(context, currency),
                          ),
                        ),
                        prefix: '1 ${currencyOf(base).symbol} =',
                        value: shownTyped(context, _rate),
                        placeholder: '',
                        unit: currencyOf(quote).symbol,
                        focused: _keypad && _typing == _Typing.rate,
                        selected:
                            _keypad && _typing == _Typing.rate && _selected,
                        onTap: () => _openKeypad(_Typing.rate),
                        onSelect: () => _select(_Typing.rate),
                        note: _name.text.trim().isEmpty
                            ? l.accountRateNoteUnnamed(_main!.code)
                            : l.accountRateNote(_name.text.trim(), _main!.code),
                      ),
                    ],
                    if (!widget._startsToday) ...[
                      const SizedBox(height: 16),
                      FieldLabel(l.accountOpeningDate),
                      DateField(text: _dateText(l), onTap: _pickDate),
                      const SizedBox(height: 8),
                      HelpText(l.accountOpeningDateHelp),
                    ],
                  ],
                  if (currency != null) ...[
                    const SizedBox(height: 16),
                    FieldLabel(l.overdraftLabel),
                    _overdraftCard(l, currency),
                    ..._belowZeroWarning(l),
                  ],
                  if (widget.below case final below?) ...[
                    const SizedBox(height: 24),
                    below,
                  ],
                  if (_editing) ...[
                    const SizedBox(height: 24),
                    SettingsCard(
                      children: [
                        SettingsRow(
                          label: l.accountArchive,
                          danger: true,
                          onTap: _archive,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    HelpText(l.accountArchiveHelp),
                  ],
                ],
              ),
            ),
            if (_keypad)
              KeypadPanel(
                keypad: KibuoKeypad(
                  onKey: _key,
                  onDelete: _delete,
                  // « − » only for a balance that may go below zero.
                  onMinus: !_overdraft
                      ? null
                      : _typing == _Typing.current
                      ? () =>
                            setState(() => _currentNegative = !_currentNegative)
                      : _typing == _Typing.opening && !_editing
                      ? () =>
                            setState(() => _openingNegative = !_openingNegative)
                      : null,
                  // A rate may have decimals whatever its currencies.
                  allowDecimal:
                      _typing == _Typing.rate ||
                      (currency?.usesDecimals ?? false),
                  decimalSeparator: NumberFormat.decimalPattern(_lang)
                      .symbols
                      .DECIMAL_SEP,
                ),
                done: l.keypadDone,
                onDone: () => setState(() => _keypad = false),
              )
            else
              Padding(
                padding: widget._firstLaunch
                    ? const EdgeInsets.fromLTRB(24, 8, 24, 24)
                    : const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: KibuoButton(
                  label:
                      widget.action ??
                      (_editing ? l.accountSave : l.accountCreate),
                  onPressed:
                      currency == null ||
                          _currentRefused ||
                          _openingRefused ||
                          // Nothing typed yet (DIRECTION, 25 November).
                          (widget._firstLaunch &&
                              _name.text.trim().isEmpty &&
                              _typed.isEmpty &&
                              _current.isEmpty)
                      ? null
                      : _save,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TypeGrid extends StatelessWidget {
  const _TypeGrid({
    required this.labels,
    required this.chosen,
    required this.onPick,
  });

  final AccountTypeLabels labels;
  final AccountType chosen;
  final ValueChanged<AccountType> onPick;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in labels.all)
              SizedBox(
                width: width,
                child: _TypeChip(
                  icon: labels.icon(t),
                  label: labels.name(t),
                  on: t == chosen,
                  onTap: () => onPick(t),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = on ? KibuoColors.surface : KibuoColors.ink;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? KibuoColors.ink : KibuoColors.surface,
        borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: KibuoTheme.heightTouch,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: 8),
                  // Two lines in its 44 rather than cut (« Mobile money »),
                  // closer together, so both hold at 115 % (owner, 12
                  // December 2026).
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final style = KibuoType.rowLabel.copyWith(color: fg);
                        final one = textHolds(
                          context,
                          TextSpan(text: label),
                          box.maxWidth,
                          style: style,
                        );
                        return Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: one ? style : style.copyWith(height: 1.05),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Typing { opening, limit, current, rate }

/// « Corriger le solde de M-Pesa ? » (canvas RegulFeuille): before and
/// after, then the operation that makes up the difference, its category
/// changeable, and « Ajouter la régularisation ».
class _AdjustSheet extends StatefulWidget {
  const _AdjustSheet({
    required this.before,
    required this.after,
    required this.amount,
    required this.kind,
    required this.categories,
    required this.initial,
    required this.onCategory,
    required this.note,
    required this.onNote,
  });

  /// Proposed: « Solde corrigé : 45,00 $ → 50,00 $ ».
  final String note;
  final ValueChanged<String> onNote;

  final String before;
  final String after;
  final String amount;
  final CategoryKind kind;
  final List<CategoryInfo> categories;
  final CategoryInfo? initial;
  final ValueChanged<CategoryInfo> onCategory;

  @override
  State<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends State<_AdjustSheet> {
  late CategoryInfo? _category = widget.initial;
  late final _note = TextEditingController(text: widget.note);
  final _noteFocus = FocusNode();
  bool _noteTouched = false;

  @override
  void initState() {
    super.initState();
    // Touched the first time, the proposed note is selected: what is typed
    // replaces it.
    _noteFocus.addListener(() {
      if (!_noteFocus.hasFocus || _noteTouched) return;
      _noteTouched = true;
      _note.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _note.text.length,
      );
    });
    _note.addListener(() => widget.onNote(_note.text));
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final picked = await pickCategory(
      context,
      categories: widget.categories,
      current: _category?.id,
    );
    if (picked == null) return;
    widget.onCategory(picked);
    setState(() => _category = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final out = widget.kind == CategoryKind.out;
    Widget side(String label, String value, {bool muted = false}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KibuoType.caption),
          Text(
            value,
            style: KibuoType.cardTitle.copyWith(
              color: muted ? KibuoColors.inkMuted : null,
            ),
          ),
        ],
      ),
    );
    final parent = _category?.parentId == null
        ? null
        : widget.categories
              .where((c) => c.id == _category!.parentId)
              .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: KibuoColors.surface,
            borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
          ),
          child: Row(
            children: [
              side(l.adjustInKibuo, widget.before, muted: true),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  KibuoIcons.arrowRight,
                  size: 18,
                  color: KibuoColors.inkSecondary,
                ),
              ),
              side(l.adjustReal, widget.after),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(l.adjustHelp, style: KibuoType.help),
        ),
        const SizedBox(height: 12),
        Material(
          color: KibuoColors.surface,
          borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              EntryField(
                icon: out ? KibuoIcons.arrowDown : KibuoIcons.arrowUp,
                label: out ? l.entryExpense : l.entryIncome,
                value: '${out ? '−' : '+'}${widget.amount}',
              ),
              EntryField(
                leading: _category == null
                    ? null
                    : CategoryTile(category: _category!, size: 32),
                icon: KibuoIcons.tag,
                label: l.entryCategory,
                value: _category == null
                    ? null
                    : parent == null
                    ? categoryName(l, _category!)
                    : '${categoryName(l, parent)} › '
                          '${categoryName(l, _category!)}',
                placeholder: l.entryChoose,
                onTap: _choose,
              ),
              // The note, rewritten at will: its first line names the
              // operation (PRODUCT, 29 November 2026).
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          KibuoIcons.list,
                          size: 14,
                          color: KibuoColors.inkSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(l.entryNote, style: KibuoType.caption),
                      ],
                    ),
                    TextField(
                      controller: _note,
                      focusNode: _noteFocus,
                      minLines: 1,
                      maxLines: 3,
                      style: KibuoType.body.copyWith(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: l.entryNoteHint,
                        hintStyle: KibuoType.body.copyWith(
                          fontSize: 15,
                          color: KibuoColors.inkMuted,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        KibuoButton(
          label: l.adjustAdd,
          onPressed: _category == null
              ? null
              : () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => IconTile(
    icon: icon,
    tint: KibuoColors.background,
    ink: KibuoColors.inkSecondary,
    iconSize: 20,
    radius: 11,
  );
}
