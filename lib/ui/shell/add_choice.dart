import 'package:flutter/widgets.dart';

import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';

/// What the + button can create, in the order of the « Ajouter » sheet.
enum AddChoice {
  expense(icon: KibuoIcons.arrowDown),
  income(icon: KibuoIcons.arrowUp),
  transfer(icon: KibuoIcons.arrowsLeftRight),
  debt(icon: KibuoIcons.handCoins),
  project(icon: KibuoIcons.target);

  const AddChoice({required this.icon});

  final IconData icon;

  /// Its tile's tint, in the theme's colours.
  Color get tint => switch (this) {
    expense || debt => KibuoColors.debtTint,
    income => KibuoColors.accentTintStrong,
    transfer => KibuoColors.background,
    project => KibuoColors.projectTint,
  };

  /// Its icon's ink on that tint.
  Color get ink => switch (this) {
    expense || debt => KibuoColors.debtInk,
    income => KibuoColors.accent,
    transfer => KibuoColors.inkSecondary,
    project => KibuoColors.projectInk,
  };

  /// Name on the sheet's tile.
  String label(AppLocalizations l) => switch (this) {
    expense => l.addExpense,
    income => l.addIncome,
    transfer => l.addTransfer,
    debt => l.addDebt,
    project => l.addProject,
  };

  /// Small text under the name on the sheet.
  String hint(AppLocalizations l) => switch (this) {
    expense => l.addExpenseHint,
    income => l.addIncomeHint,
    transfer => l.addTransferHint,
    debt => l.addDebtHint,
    project => l.addProjectHint,
  };

  /// Name under the tile in the fan, on up to two lines.
  String fanLabel(AppLocalizations l) => switch (this) {
    debt => l.addDebtFan,
    project => l.addProjectFan,
    _ => label(l),
  };

  /// Title of the entry screen it opens.
  String entryTitle(AppLocalizations l) => switch (this) {
    expense => l.addExpenseTitle,
    income => l.addIncomeTitle,
    transfer => l.addTransferTitle,
    debt => l.addDebtTitle,
    project => l.addProjectTitle,
  };
}
