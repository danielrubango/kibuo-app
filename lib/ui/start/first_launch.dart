import 'package:flutter/material.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/backup_service.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/first_launch_store.dart';
import 'package:kibuo/data/first_steps_store.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/currency.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/transactions/search.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/accounts/account_form_screen.dart';
import 'package:kibuo/ui/accounts/account_types.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/backup/auto_backup_task.dart';
import 'package:kibuo/ui/backup/backup_files.dart';
import 'package:kibuo/ui/backup/backup_folders.dart';
import 'package:kibuo/ui/backup/start_restore_sheet.dart';
import 'package:kibuo/ui/brand/kibuo_mark.dart';
import 'package:kibuo/ui/device_country.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/choice_tile.dart';
import 'package:kibuo/ui/kit/fields.dart';
import 'package:kibuo/ui/kit/icon_tile.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/lock/create_pin_screen.dart';
import 'package:kibuo/ui/lock/lock_controller.dart';
import 'package:kibuo/ui/money/money_format.dart';
import 'package:kibuo/ui/settings/currency_screens.dart';
import 'package:kibuo/ui/settings/language_sheet.dart';
import 'package:kibuo/ui/start/data_gate.dart';
import 'package:kibuo/ui/start/launch_end.dart';
import 'package:kibuo/ui/start/start_entrance.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:path_provider/path_provider.dart';

/// What step 4 needs for « Sauvegardes automatiques »: the phone's own by
/// default, fakes in tests.
class LaunchBackups {
  const LaunchBackups({
    this.service,
    this.folders = const DeviceBackupFolders(),
    this.schedule = scheduleAutoBackup,
  });

  final BackupService Function(KibuoDatabase db)? service;
  final BackupFolders folders;
  final Future<void> Function({required bool on}) schedule;

  BackupService serviceFor(KibuoDatabase db) =>
      service?.call(db) ??
      BackupService(db: db, appFolder: getApplicationSupportDirectory);
}

/// Shows the guided first launch on a new app, then [child] (PRODUCT), which
/// comes in after the coin has fallen into the piggy bank ([LaunchEnd]).
/// Also applies the language chosen in kibuo when Android does not keep it.
class FirstLaunchGate extends StatefulWidget {
  const FirstLaunchGate({
    super.key,
    required this.child,
    this.backups = const LaunchBackups(),
  });

  final Widget child;
  final LaunchBackups backups;

  @override
  State<FirstLaunchGate> createState() => _FirstLaunchGateState();
}

class _FirstLaunchGateState extends State<FirstLaunchGate> {
  KibuoDatabase? _db;
  bool? _needed;
  int _step = 1;

  /// « Commencer » touched: the end plays (PRODUCT, 4 December 2026).
  bool _ending = false;

  /// The steps keep their state as the end puts them under the logo.
  final _steps = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = KibuoData.maybeOf(context);
    if (db == null || db == _db) return;
    _db = db;
    _check(db);
  }

  Future<void> _check(KibuoDatabase db) async {
    final store = FirstLaunchStore(db);
    final language = await store.language();
    if (language != null) appLanguageChoice.value = Locale(language);
    final needed = await store.needed();
    final step = needed ? await store.step() : 1;
    if (mounted) {
      setState(() {
        _needed = needed;
        _step = step;
      });
      // The first launch needs no figures: the logo can leave.
      if (needed) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => StartEntrance.tellReady(context),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;
    if (db == null) return widget.child;
    return switch (_needed) {
      null => ColoredBox(color: KibuoColors.background),
      false => widget.child,
      true => LaunchEnd(
        playing: _ending,
        steps: FirstLaunchFlow(
          key: _steps,
          db: db,
          step: _step,
          backups: widget.backups,
          onDone: () => setState(() => _ending = true),
        ),
        child: widget.child,
      ),
    };
  }
}

/// The four steps (canvas Lancement1 to Lancement4): language, main
/// currency, first account, protection. Android's back goes one step back.
class FirstLaunchFlow extends StatefulWidget {
  const FirstLaunchFlow({
    super.key,
    required this.db,
    required this.step,
    required this.onDone,
    this.backups = const LaunchBackups(),
  });

  final KibuoDatabase db;
  final int step;
  final VoidCallback onDone;
  final LaunchBackups backups;

  @override
  State<FirstLaunchFlow> createState() => _FirstLaunchFlowState();
}

class _FirstLaunchFlowState extends State<FirstLaunchFlow> {
  late int _step = widget.step;
  late final _store = FirstLaunchStore(widget.db);
  late final _accounts = AccountRepository(widget.db);
  late final _currencies = CurrencyRepository(widget.db);

  Future<void> _go(int step) async {
    await _store.reached(step);
    if (mounted) setState(() => _step = step);
  }

  /// « J'ai une sauvegarde » (canvas RestauNeuf): the language, currency
  /// and settings come from it, the steps are skipped.
  Future<void> _pickBackup() async {
    final picked = await DeviceBackupFiles.instance.pick();
    if (picked != null && mounted) await _restore(picked);
  }

  Future<void> _restore(PickedBackup picked) async {
    final restore = KibuoRestore.maybeOf(context);
    if (restore == null) return;
    await runStartRestore(
      context,
      picked,
      replace: restore.replace,
      afterward: restore.afterStart,
    );
  }

  /// « Commencer »: the steps are over, even while they fade.
  var _finished = false;

  Future<void> _finish() async {
    // « Pour bien démarrer » on Accueil (PRODUCT, 2 December 2026): its
    // steps fixed now, the backup's only if it was left off.
    final backup = await widget.backups.serviceFor(widget.db).state();
    await FirstStepsStore(widget.db).start(backupOn: backup.auto);
    await _store.finish();
    _finished = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    // A .kibuo touched while setting up: the same sheet (PRODUCT).
    return WhenBackupOpened(onOpened: _restore, child: _flow(context));
  }

  Widget _flow(BuildContext context) {
    return PopScope(
      // Back: the step before; from the first, Android closes kibuo.
      canPop: _step == 1 || _step == 4,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _step > 1 && !_finished) _go(_step - 1);
      },
      child: switch (_step) {
        1 => _LanguageStep(
          store: _store,
          onNext: () => _go(2),
          onBackup: _pickBackup,
        ),
        2 => _CurrencyStep(currencies: _currencies, onNext: () => _go(3)),
        3 => _accountStep(context),
        _ => _ProtectionStep(
          onStart: _finish,
          backups: widget.backups,
          service: widget.backups.serviceFor(widget.db),
        ),
      },
    );
  }

  Widget _accountStep(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AccountFormScreen(
      accounts: _accounts,
      currencies: _currencies,
      intro: _StepIntro(
        step: 3,
        title: l.firstAccountTitle,
        text: l.firstAccountText,
      ),
      action: l.firstContinue,
      onCreated: (_) => _go(4),
      below: _OtherAccounts(
        db: widget.db,
        accounts: _accounts,
        currencies: _currencies,
      ),
    );
  }
}

/// Step 3's other accounts (canvas LancementComptesB, PRODUCT 2 December
/// 2026): each made in its own page with « Ajouter un autre compte », kept
/// at once, and listed with its balance and rate; touching one opens it as
/// in Comptes. Every account already made is one of them: the step's own is
/// made at « Continuer ».
class _OtherAccounts extends StatefulWidget {
  const _OtherAccounts({
    required this.db,
    required this.accounts,
    required this.currencies,
  });

  final KibuoDatabase db;
  final AccountRepository accounts;
  final CurrencyRepository currencies;

  @override
  State<_OtherAccounts> createState() => _OtherAccountsState();
}

class _OtherAccountsState extends State<_OtherAccounts> {
  List<({AccountInfo account, CurrencyInfo currency, ExchangeRate? rate})>
  _rows = const [];
  List<CustomAccountType> _custom = const [];
  String? _main;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final accounts = await widget.accounts.accounts();
    final custom = await widget.accounts.types();
    final mainCode = await widget.currencies.primaryCurrency();
    final main = mainCode == null
        ? null
        : await widget.currencies.currency(mainCode);
    final rows =
        <({AccountInfo account, CurrencyInfo currency, ExchangeRate? rate})>[];
    for (final account in accounts) {
      final currency = await widget.currencies.currency(account.currency);
      ExchangeRate? rate;
      if (main != null && currency.code != main.code) {
        final latest = await widget.currencies.latestRate(
          main.code,
          currency.code,
        );
        final (base, quote) = rateDirection(main: main, other: currency);
        rate = latest?.rate.toward(base, quote);
      }
      rows.add((account: account, currency: currency, rate: rate));
    }
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _custom = custom;
      _main = mainCode;
    });
  }

  Future<void> _add() async {
    // Back on the step, the list shows, not the phone's keyboard.
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AccountFormScreen(
          accounts: widget.accounts,
          currencies: widget.currencies,
          action: AppLocalizations.of(context).firstAddAccountButton,
          setup: true,
        ),
      ),
    );
    await _load();
  }

  Future<void> _open(AccountInfo account) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountFormScreen(
          accounts: widget.accounts,
          currencies: widget.currencies,
          account: account,
          categories: CategoryRepository(widget.db),
          transactions: TransactionRepository(widget.db),
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final labels = AccountTypeLabels(l, _custom);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_rows.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(l.firstOtherAccounts, style: KibuoType.sectionTitle),
          ),
          SettingsCard(
            children: [
              for (final row in _rows)
                InkWell(
                  onTap: () => _open(row.account),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(
                      children: [
                        IconTile(icon: labels.icon(row.account.type)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.account.name,
                                style: KibuoType.rowLabel.weight(600),
                              ),
                              Text(
                                '${labels.name(row.account.type)} · '
                                '${row.currency.code}',
                                style: KibuoType.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatMoney(
                                row.account.balance,
                                row.currency,
                                lang,
                              ),
                              style: KibuoType.cardTitle.copyWith(fontSize: 16),
                            ),
                            if (row.currency.code != _main)
                              Text(
                                row.rate == null
                                    ? l.accountsNoRate
                                    : formatRate(row.rate!, lang),
                                style: KibuoType.caption,
                              ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          KibuoIcons.caretRight,
                          size: 16,
                          color: KibuoColors.inkMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        KibuoButton(
          label: l.firstAddAccount,
          kind: ButtonKind.create,
          icon: KibuoIcons.plusBold,
          onPressed: _add,
        ),
      ],
    );
  }
}

/// « Étape 2 sur 4 », the title and its line (canvas Lancement2).
class _StepIntro extends StatelessWidget {
  const _StepIntro({
    required this.step,
    required this.title,
    required this.text,
  });

  final int step;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepTitle(step: l.firstStep(step, 4), title: title),
        const SizedBox(height: 8),
        Text(
          text,
          style: KibuoType.body.copyWith(
            fontSize: 15,
            height: 22 / 15,
            color: KibuoColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}

/// A step's page: its content, then its button at the bottom.
class _StepPage extends StatelessWidget {
  const _StepPage({
    required this.children,
    required this.action,
    required this.onAction,
    this.top = 32,
    this.below,
  });

  final List<Widget> children;
  final String action;
  final VoidCallback? onAction;
  final double top;

  /// Under the button: « J'ai une sauvegarde » at the first step.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KibuoColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24, top, 24, 16),
                children: children,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, below == null ? 24 : 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KibuoButton(label: action, onPressed: onAction),
                  if (below case final below?) ...[
                    const SizedBox(height: 4),
                    below,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 1 (canvas Lancement1): the logo, « Bienvenue sur kibuo », and the
/// language, the phone's being chosen first. Choosing it changes kibuo's
/// language at once.
class _LanguageStep extends StatelessWidget {
  const _LanguageStep({
    required this.store,
    required this.onNext,
    required this.onBackup,
  });

  final FirstLaunchStore store;
  final VoidCallback onNext;
  final VoidCallback onBackup;

  static const _names = {'fr': 'Français', 'en': 'English'};

  Future<void> _pick(String code) => chooseAppLanguage(store, code);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = Localizations.localeOf(context).languageCode;
    return _StepPage(
      top: 64,
      action: l.firstContinue,
      onAction: onNext,
      below: BackupLink(onPressed: onBackup),
      children: [
        const Align(alignment: Alignment.centerLeft, child: _AppIcon()),
        const SizedBox(height: 32),
        Text(
          l.firstWelcome,
          style: KibuoType.highlight.copyWith(fontSize: 32, height: 38 / 32),
        ),
        const SizedBox(height: 8),
        Text(
          l.firstWelcomeText,
          style: KibuoType.body.copyWith(
            fontSize: 16,
            height: 24 / 16,
            color: KibuoColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          l.firstLanguage,
          style: KibuoType.rowLabel.copyWith(
            fontWeight: FontWeight.w600,
            fontVariations: const [FontVariation.weight(600)],
          ),
        ),
        const SizedBox(height: 12),
        for (final language in appLanguages) ...[
          ChoiceTile(
            label: _names[language.languageCode]!,
            chosen: language.languageCode == now,
            onTap: () => _pick(language.languageCode),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// kibuo's icon: the logo on its night square (canvas Lancement1).
class _AppIcon extends StatelessWidget {
  const _AppIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: KibuoPalette.night.background,
        borderRadius: BorderRadius.circular(88 * 22 / 96),
      ),
      child: const CustomPaint(painter: KibuoMarkPainter()),
    );
  }
}

/// Step 2 (canvas Lancement2): the currencies of the phone's country, the
/// search over all of them, its own currency chosen first.
class _CurrencyStep extends StatefulWidget {
  const _CurrencyStep({required this.currencies, required this.onNext});

  final CurrencyRepository currencies;
  final VoidCallback onNext;

  @override
  State<_CurrencyStep> createState() => _CurrencyStepState();
}

class _CurrencyStepState extends State<_CurrencyStep> {
  String? _country;
  String? _code;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final country = await deviceCountry();
    final code =
        await widget.currencies.primaryCurrency() ??
        defaultPrimaryCurrency(country);
    if (mounted) {
      setState(() {
        _country = country;
        _code = code;
      });
    }
  }

  Future<void> _next() async {
    final code = _code;
    if (code == null) return;
    await widget.currencies.setPrimaryCurrency(code);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lists = currenciesForChoosing(countryCode: _country);
    final q = SearchQuery.parse(_query);
    final chosen = _code == null ? null : currencyOf(_code!);
    final shown = q.isEmpty
        ? [
            ...lists.top,
            if (chosen != null && !lists.top.contains(chosen)) chosen,
          ]
        : [
            for (final c in [...lists.top, ...lists.rest])
              if (q.find(c.code) != null ||
                  q.find(c.nameFr) != null ||
                  q.find(c.nameEn) != null)
                c,
          ];
    return _StepPage(
      action: l.firstContinue,
      onAction: _code == null ? null : _next,
      children: [
        _StepIntro(
          step: 2,
          title: l.firstCurrencyTitle,
          text: l.firstCurrencyText,
        ),
        const SizedBox(height: 20),
        KibuoTextField(
          label: l.firstCurrencySearch,
          hint: l.firstCurrencySearchHint,
          textCapitalization: TextCapitalization.none,
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 14),
        for (final c in shown) ...[
          ChoiceTile(
            label: currencyName(context, c),
            code: c.code,
            chosen: c.code == _code,
            onTap: () => setState(() => _code = c.code),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Step 4 (canvas Lancement4, Lancement4Sauvegarde 3 A): « Verrouiller
/// l'application » and « Sauvegardes automatiques », then « Commencer »,
/// which creates the code first when it is on, and turns the backups on.
class _ProtectionStep extends StatefulWidget {
  const _ProtectionStep({
    required this.onStart,
    required this.backups,
    required this.service,
  });

  final Future<void> Function() onStart;
  final LaunchBackups backups;
  final BackupService service;

  @override
  State<_ProtectionStep> createState() => _ProtectionStepState();
}

class _ProtectionStepState extends State<_ProtectionStep> {
  bool _lock = false;
  bool _backup = false;
  bool _read = false;

  /// On: Android's folder picker first; none chosen, it stays off.
  Future<void> _setBackup(bool on) async {
    if (!on) {
      setState(() => _backup = false);
      return;
    }
    final picked = await widget.backups.folders.pick();
    if (picked == null || !mounted) return;
    await widget.service.setFolder(picked);
    if (mounted) setState(() => _backup = true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Left while the code was being made: the lock is already on.
    if (_read) return;
    _read = true;
    _lock = KibuoLock.maybeControllerOf(context)?.hasPin ?? false;
  }

  Future<void> _start() async {
    final lock = KibuoLock.maybeControllerOf(context);
    if (!_lock && lock != null && lock.hasPin) await lock.removePin();
    if (!mounted) return;
    if (_lock && lock != null && !lock.hasPin) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => CreatePinScreen(controller: lock)),
      );
      // Given up on the way: the choice stays to be made.
      if (!lock.hasPin) return;
    }
    if (_backup) {
      // The first backup follows at kibuo's opening: none was made yet.
      await widget.service.setAuto(on: true);
      await widget.backups.schedule(on: true);
    }
    await widget.onStart();
  }

  /// A choice of step 4: its own white card, title, help, the switch.
  Widget _choice({
    required String title,
    required String help,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Material(
    color: KibuoColors.surface,
    borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
    clipBehavior: Clip.antiAlias,
    child: SwitchRow(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      value: value,
      onChanged: onChanged,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: KibuoType.itemName),
          const SizedBox(height: 4),
          Text(
            help,
            style: KibuoType.body.copyWith(
              height: 20 / 14,
              color: KibuoColors.inkSecondary,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _StepPage(
      action: l.firstStart,
      onAction: _start,
      children: [
        _StepIntro(
          step: 4,
          title: l.firstProtectTitle,
          text: l.firstProtectText,
        ),
        const SizedBox(height: 20),
        _choice(
          title: l.firstLockTitle,
          help: l.firstLockHelp,
          value: _lock,
          onChanged: (on) => setState(() => _lock = on),
        ),
        const SizedBox(height: 10),
        _choice(
          title: l.firstBackupTitle,
          help: l.firstBackupHelp,
          value: _backup,
          onChanged: _setBackup,
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            l.firstLater,
            style: KibuoType.body.copyWith(
              height: 20 / 14,
              color: KibuoColors.inkSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
