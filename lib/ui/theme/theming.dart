import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';

/// The palette of the phone's light or dark setting: « Comme le téléphone »,
/// the default of « Apparence » (PRODUCT: Thème sombre, 29 November 2026;
/// the setting itself comes later). Above the whole app: it sets
/// [KibuoColors.current] before the first build, and when the phone
/// changes, builds and paints every widget again with the new palette, so
/// no screen keeps a colour of the old one and nothing loses its place.
class KibuoTheming extends StatefulWidget {
  const KibuoTheming({super.key, required this.child});

  final Widget child;

  /// The palette of a brightness.
  static KibuoPalette paletteOf(Brightness brightness) =>
      brightness == Brightness.dark ? KibuoPalette.night : KibuoPalette.day;

  @override
  State<KibuoTheming> createState() => _KibuoThemingState();
}

class _KibuoThemingState extends State<KibuoTheming>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _apply();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_apply()) _refreshAll();
  }

  /// Sets the palette of the phone's brightness; true when it changed.
  bool _apply() {
    final palette = KibuoTheming.paletteOf(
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
