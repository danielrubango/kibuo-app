import 'package:kibuo/l10n/app_localizations.dart';

/// The six themes of « Toutes les questions » (canvas AideToutes).
enum HelpTheme {
  start,
  accounts,
  operations,
  debts,
  backup,
  security;

  String title(AppLocalizations l) => switch (this) {
    start => l.helpThemeStart,
    accounts => l.helpThemeAccounts,
    operations => l.helpThemeOperations,
    debts => l.helpThemeDebts,
    backup => l.helpThemeBackup,
    security => l.helpThemeSecurity,
  };
}

/// Where an answer's link leads (« Ouvrir les projets › »).
enum HelpLink {
  privacy,
  accounts,
  currencies,
  recurrences,
  budgets,
  monthStart,
  debts,
  projects,
  backup,
  export,
  recovery;

  String label(AppLocalizations l) => switch (this) {
    privacy => l.helpLinkPrivacy,
    accounts => l.helpLinkAccounts,
    currencies => l.helpLinkCurrencies,
    recurrences => l.helpLinkRecurrences,
    budgets => l.helpLinkBudgets,
    monthStart => l.helpLinkMonthStart,
    debts => l.helpLinkDebts,
    projects => l.helpLinkProjects,
    backup => l.helpLinkBackup,
    export => l.helpLinkExport,
    recovery => l.helpLinkRecovery,
  };
}

/// One question of Aide et support (PRODUCT, 5 and 7 December 2026), in
/// the order of « Toutes les questions ». Its [number] is what the usage
/// measure counts: a number is never given to another question.
enum HelpTopic {
  available(1, HelpTheme.start),
  offline(2, HelpTheme.start),
  privacy(3, HelpTheme.start, HelpLink.privacy),
  fixBalance(4, HelpTheme.accounts, HelpLink.accounts),
  rate(5, HelpTheme.accounts, HelpLink.currencies),
  repeat(6, HelpTheme.operations, HelpLink.recurrences),
  draft(7, HelpTheme.operations),
  budget(8, HelpTheme.operations, HelpLink.budgets),
  monthStart(9, HelpTheme.operations, HelpLink.monthStart),
  debt(10, HelpTheme.debts, HelpLink.debts),
  project(11, HelpTheme.debts, HelpLink.projects),
  newPhone(12, HelpTheme.backup, HelpLink.backup),
  backupPassword(13, HelpTheme.backup, HelpLink.backup),
  uninstall(14, HelpTheme.backup, HelpLink.backup),
  export(15, HelpTheme.backup, HelpLink.export),
  forgotPin(16, HelpTheme.security, HelpLink.recovery);

  const HelpTopic(this.number, this.theme, [this.link]);

  final int number;
  final HelpTheme theme;

  /// The screen to open after reading; none when no single screen helps.
  final HelpLink? link;

  /// « Questions fréquentes », in the order of canvas AidePage.
  static const frequent = [available, project, privacy, forgotPin, rate];

  String question(AppLocalizations l) => switch (this) {
    available => l.helpQAvailable,
    offline => l.helpQOffline,
    privacy => l.helpQPrivacy,
    fixBalance => l.helpQFixBalance,
    rate => l.helpQRate,
    repeat => l.helpQRepeat,
    draft => l.helpQDraft,
    budget => l.helpQBudget,
    monthStart => l.helpQMonthStart,
    debt => l.helpQDebt,
    project => l.helpQProject,
    newPhone => l.helpQNewPhone,
    backupPassword => l.helpQBackupPassword,
    uninstall => l.helpQUninstall,
    export => l.helpQExport,
    forgotPin => l.helpQForgotPin,
  };

  /// The answer's paragraphs; in the text, an empty line between two.
  List<String> answer(AppLocalizations l) => switch (this) {
    available => l.helpAAvailable,
    offline => l.helpAOffline,
    privacy => l.helpAPrivacy,
    fixBalance => l.helpAFixBalance,
    rate => l.helpARate,
    repeat => l.helpARepeat,
    draft => l.helpADraft,
    budget => l.helpABudget,
    monthStart => l.helpAMonthStart,
    debt => l.helpADebt,
    project => l.helpAProject,
    newPhone => l.helpANewPhone,
    backupPassword => l.helpABackupPassword,
    uninstall => l.helpAUninstall,
    export => l.helpAExport,
    forgotPin => l.helpAForgotPin,
  }.split('\n\n');
}
