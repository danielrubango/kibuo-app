import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:kibuo/data/appearance_store.dart';
import 'package:kibuo/domain/appearance.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';

/// Réglages › Apparence (PRODUCT: Thème sombre, 29 November 2026): Clair,
/// Sombre, or Comme le téléphone, the default. Read before kibuo's first
/// screen ([loadAppearance]), changed by its sheet; [KibuoTheming] follows.
final appearanceChoice = ValueNotifier<Appearance>(Appearance.system);

/// Reads the appearance kept on this phone, before kibuo's first screen and
/// again after « Effacer et repartir de zéro », and tells Android.
Future<void> loadAppearance(AppearanceStore store) async {
  appearanceChoice.value = await store.read();
  unawaited(setAndroidAppearance(appearanceChoice.value));
}

const _device = MethodChannel('kibuo/device');

/// Android 12 and more keep kibuo's appearance as kibuo's own, so their
/// start screen opens in it too; older ones open in the phone's.
Future<void> setAndroidAppearance(Appearance choice) async {
  try {
    await _device.invokeMethod<bool>('appNightMode', choice.name);
  } on MissingPluginException {
    // Not on Android: kibuo alone follows the choice.
  } on PlatformException {
    // Android refused: kibuo alone follows the choice.
  }
}

/// The palette of the choice in Réglages › Apparence, or of the phone's
/// light or dark setting. Above the whole app: it sets
/// [KibuoColors.current] before the first build, and when the choice or
/// the phone changes, builds and paints every widget again with the new
/// palette, so no screen keeps a colour of the old one and nothing loses
/// its place.
class KibuoTheming extends StatefulWidget {
  const KibuoTheming({super.key, required this.child});

  final Widget child;

  /// The palette of a choice, on a phone set to [phone].
  static KibuoPalette paletteOf(Appearance choice, Brightness phone) =>
      switch (choice) {
        Appearance.light => KibuoPalette.day,
        Appearance.dark => KibuoPalette.night,
        Appearance.system =>
          phone == Brightness.dark ? KibuoPalette.night : KibuoPalette.day,
      };

  @override
  State<KibuoTheming> createState() => _KibuoThemingState();
}

class _KibuoThemingState extends State<KibuoTheming>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appearanceChoice.addListener(_changed);
    _apply();
  }

  @override
  void dispose() {
    appearanceChoice.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _changed();

  void _changed() {
    if (_apply()) _refreshAll();
  }

  /// Sets the palette of the choice and the phone; true when it changed.
  bool _apply() {
    final palette = KibuoTheming.paletteOf(
      appearanceChoice.value,
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
    if (identical(KibuoColors.current, palette)) return false;
    KibuoColors.current = palette;
    return true;
  }

  /// Colours are read while building and painting: every element is built
  /// again and every render object painted again (a painter's
  /// shouldRepaint does not see a palette change).
  void _refreshAll() {
    void build(Element element) {
      element.markNeedsBuild();
      element.visitChildren(build);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(build);

    void paint(RenderObject render) {
      render.markNeedsPaint();
      render.visitChildren(paint);
    }

    for (final view in RendererBinding.instance.renderViews) {
      paint(view);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
