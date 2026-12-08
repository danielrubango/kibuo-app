import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/help/help_figure.dart';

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
  recovery,
  notificationGuide;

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
    notificationGuide => l.helpLinkGuide,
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
  forgotPin(16, HelpTheme.security, HelpLink.recovery),
  // Opens the notifications guide itself (owner, 7 December 2026).
  reminders(17, HelpTheme.operations, HelpLink.notificationGuide);

  const HelpTopic(this.number, this.theme, [this.link]);

  final int number;
  final HelpTheme theme;

  /// The screen to open after reading; none when no single screen helps.
  final HelpLink? link;

  /// « Questions fréquentes », in the order of canvas AidePage.
  static const frequent = [available, project, privacy, forgotPin, rate];

  /// Its link opens at once, without an answer page: the notifications
  /// guide is the answer.
  bool get direct => this == reminders;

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
    reminders => l.helpQReminders,
  };

  /// The capture or the animation of the answer (PRODUCT, 7 December 2026):
  /// an animation when the way crosses several screens, a capture when one
  /// is enough, nothing for an idea. Images and fingers: tool/help_captures/.
  HelpFigure? get figure => switch (this) {
    fixBalance => const HelpFigure([
      HelpFrame('plus', 'plus.accounts'),
      HelpFrame('accounts', 'accounts.mpesa'),
      HelpFrame('account-edit', 'accountEdit.save'),
      HelpFrame('account-adjust', 'accountAdjust.add'),
    ], after: 0),
    rate => const HelpFigure([HelpFrame('rate-sheet')], after: 1),
    repeat => const HelpFigure([
      HelpFrame('entry-expense', 'entryExpense.repeat'),
      HelpFrame('repeat', 'repeat.save'),
      HelpFrame('entry-repeat', 'entryRepeat.save'),
    ], after: 0),
    draft => const HelpFigure([HelpFrame('operations-draft')], after: 1),
    budget => const HelpFigure([HelpFrame('budgets')], after: 1),
    monthStart => const HelpFigure([HelpFrame('month-start')], after: 0),
    debt => const HelpFigure([
      HelpFrame('plus', 'plus.debts'),
      HelpFrame('debts', 'debts.new'),
      HelpFrame('debt-new', 'debtNew.save'),
    ], after: 1),
    project => const HelpFigure([
      HelpFrame('plus', 'plus.projects'),
      HelpFrame('projects', 'projects.putAside'),
      HelpFrame('project-sheet', 'projectSheet.putAside'),
    ], after: 1),
    newPhone => const HelpFigure([
      HelpFrame('backup', 'backup.now'),
      HelpFrame('backup-done', 'backupDone.send'),
      HelpFrame('welcome', 'welcome.backup'),
      HelpFrame('welcome-restore', 'welcomeRestore.restore'),
    ], after: 1),
    export => const HelpFigure([
      HelpFrame('plus', 'plus.backup'),
      HelpFrame('backup', 'backup.export'),
      HelpFrame('export', 'export.export'),
    ], after: 0),
    forgotPin => const HelpFigure([HelpFrame('lock-forgot')], after: 0),
    _ => null,
  };

  /// The answer's paragraphs; in the text, an empty line between two. The
  /// notifications guide is an answer of its own.
  List<String> answer(AppLocalizations l) =>
      direct ? const [] : _answer(l).split('\n\n');

  String _answer(AppLocalizations l) => switch (this) {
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
    reminders => '',
  };
}
