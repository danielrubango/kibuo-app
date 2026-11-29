import 'package:flutter/material.dart';
import 'package:kibuo/data/appearance_store.dart';
import 'package:kibuo/domain/appearance.dart';
import 'package:kibuo/domain/usage/usage_event.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/theme/theming.dart';
import 'package:kibuo/ui/usage/usage_measure.dart';

/// Makes [choice] kibuo's appearance at once, keeps it on this phone and
/// tells Android (PRODUCT: Thème sombre).
Future<void> chooseAppearance(AppearanceStore store, Appearance choice) async {
  appearanceChoice.value = choice;
  await store.write(choice);
  await setAndroidAppearance(choice);
}

/// A choice's name, on its line in Réglages and in its sheet.
String appearanceName(AppLocalizations l, Appearance choice) =>
    switch (choice) {
      Appearance.light => l.appearanceLight,
      Appearance.dark => l.appearanceDark,
      Appearance.system => l.appearanceSystem,
    };

/// Réglages › Apparence, a sheet like Langue's: Clair, Sombre, Comme le
/// téléphone, the current one checked; touching one chooses it and closes.
Future<void> showAppearanceSheet(
  BuildContext context,
  AppearanceStore store,
) async {
  final l = AppLocalizations.of(context);
  final current = appearanceChoice.value;
  final picked = await showKibuoSheet<Appearance>(
    context,
    title: l.settingsAppearance,
    builder: (context) => SettingsCard(
      children: [
        for (final choice in Appearance.values)
          CheckChoice(
            label: appearanceName(l, choice),
            help: '',
            on: choice == current,
            onTap: () => Navigator.of(context).pop(choice),
          ),
      ],
    ),
  );
  if (picked != null && picked != current) {
    await chooseAppearance(store, picked);
    usage.track(UsageEvent.appearance(picked));
  }
}
