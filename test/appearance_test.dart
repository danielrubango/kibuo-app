import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/appearance_store.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/domain/appearance.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/settings/settings_screen.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/theme/theming.dart';

import 'support/memory_vault.dart';

/// Réglages › Apparence (PRODUCT: Thème sombre): Clair or Sombre whatever
/// the phone does, or as the phone is set, the default; kept on this phone.
void main() {
  late KibuoDatabase db;
  late MemoryVault vault;

  setUp(() {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    vault = MemoryVault();
  });
  tearDown(() => db.close());

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      KibuoTheming(
        child: MaterialApp(
          theme: KibuoTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: appLanguages,
          home: SettingsScreen(db: db, appearance: AppearanceStore(vault)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Clair and Sombre hold whatever the phone does; by default, '
      'kibuo follows the phone', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await loadAppearance(AppearanceStore(vault));
    await openSettings(tester);
    expect(KibuoColors.current, KibuoPalette.day);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    expect(KibuoColors.current, KibuoPalette.night);

    appearanceChoice.value = Appearance.light;
    await tester.pump();
    expect(KibuoColors.current, KibuoPalette.day);

    appearanceChoice.value = Appearance.dark;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pump();
    expect(KibuoColors.current, KibuoPalette.night);
  });

  testWidgets('choosing Sombre in Réglages turns kibuo to Nuit, and kibuo '
      'opens in it next time', (tester) async {
    await openSettings(tester);
    await tester.tap(find.text('Apparence'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();
    expect(KibuoColors.current, KibuoPalette.night);

    // kibuo closed and opened again: its choice is read before its screen.
    appearanceChoice.value = Appearance.system;
    await tester.pump();
    expect(KibuoColors.current, KibuoPalette.day);
    await loadAppearance(AppearanceStore(vault));
    await tester.pump();
    expect(KibuoColors.current, KibuoPalette.night);
  });
}
