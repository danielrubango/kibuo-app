import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The largest kibuo shows itself, against its normal size: 115 %, whether
/// the phone enlarges its text (Android › Taille de la police), its display
/// (Taille d'affichage) or both (owner, 4 December 2026; DIRECTION, « Taille
/// du texte et de l'affichage »). Further, an amount is cut on Accueil.
/// Smaller, kibuo follows the phone.
const maxZoom = 1.15;

/// How large kibuo shows itself on a phone.
class Zoom {
  const Zoom._(this.pixelRatio, this.maxTextScale);

  /// [phoneRatio]: the screen's pixels in one unit, at the phone's display
  /// size; [normalRatio]: the same at Android's normal display size, or null
  /// when unknown (not Android): kibuo then follows the display size and
  /// stops the text alone.
  factory Zoom.of({required double phoneRatio, double? normalRatio}) {
    final display = phoneRatio / (normalRatio ?? phoneRatio);
    if (display <= maxZoom) return Zoom._(phoneRatio, maxZoom / display);
    return Zoom._(normalRatio! * maxZoom, 1);
  }

  /// The screen's pixels in one of kibuo's units: the phone's, or fewer
  /// when its display size passes [maxZoom].
  final double pixelRatio;

  /// The most kibuo's text grows with the phone's text size, on top of
  /// [pixelRatio], so that both together stay within [maxZoom].
  final double maxTextScale;
}

/// Lays kibuo out at its [Zoom]: past [maxZoom], as on a screen at that
/// display size, its touches brought to the same scale. With [ZoomCap]
/// above every screen, so both agree.
class KibuoBinding extends WidgetsFlutterBinding {
  KibuoBinding._();

  static KibuoBinding? _binding;

  static KibuoBinding ensureInitialized() => _binding ??= KibuoBinding._();

  /// Android's normal display size, in the screen's pixels per unit; null
  /// until read ([readNormalRatio]), and off Android.
  static double? normalRatio;

  /// How many of the phone's units one of kibuo's spans, per view: 1 below
  /// [maxZoom].
  final _stretch = <int, double>{};

  /// Android's normal display size, before kibuo's first screen.
  static Future<void> readNormalRatio() async {
    try {
      final dpi = await const MethodChannel('kibuo/device')
          .invokeMethod<int>('normalDensity');
      if (dpi != null && dpi > 0) normalRatio = dpi / 160;
    } on MissingPluginException {
      // Not on Android: the text alone stops.
    } on PlatformException {
      // Android refused: the text alone stops.
    }
  }

  @override
  ViewConfiguration createViewConfigurationFor(RenderView renderView) {
    final view = renderView.flutterView;
    final ratio = Zoom.of(
      phoneRatio: view.devicePixelRatio,
      normalRatio: normalRatio,
    ).pixelRatio;
    _stretch[view.viewId] = view.devicePixelRatio / ratio;
    final physical = BoxConstraints.fromViewConstraints(
      view.physicalConstraints,
    );
    return ViewConfiguration(
      physicalConstraints: physical,
      logicalConstraints: physical / ratio,
      devicePixelRatio: ratio,
    );
  }

  /// A touch arrives in the phone's units: brought to kibuo's.
  @override
  void handlePointerEvent(PointerEvent event) {
    final k = _stretch[event.viewId] ?? 1;
    super.handlePointerEvent(
      k == 1
          ? event
          : event.copyWith(
              position: event.position * k,
              delta: event.delta * k,
              radiusMajor: event.radiusMajor * k,
              radiusMinor: event.radiusMinor * k,
              radiusMin: event.radiusMin * k,
              radiusMax: event.radiusMax * k,
            ),
    );
  }
}

/// Gives every screen, sheet and dialog below it kibuo's [Zoom]: the
/// screen's size, margins and keyboard in kibuo's units, and the text
/// stopped at [Zoom.maxTextScale]. Once, in MaterialApp's builder.
class ZoomCap extends StatelessWidget {
  const ZoomCap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final phone = MediaQuery.of(context);
    final zoom = Zoom.of(
      phoneRatio: view.devicePixelRatio,
      normalRatio: KibuoBinding.normalRatio,
    );
    // Phone units to kibuo's: 1 below the cap.
    final k = view.devicePixelRatio / zoom.pixelRatio;
    final slop = phone.gestureSettings.touchSlop;
    return MediaQuery(
      data: phone.copyWith(
        size: phone.size * k,
        devicePixelRatio: zoom.pixelRatio,
        textScaler: phone.textScaler.clamp(maxScaleFactor: zoom.maxTextScale),
        padding: phone.padding * k,
        viewPadding: phone.viewPadding * k,
        viewInsets: phone.viewInsets * k,
        systemGestureInsets: phone.systemGestureInsets * k,
        gestureSettings: DeviceGestureSettings(
          touchSlop: slop == null ? null : slop * k,
        ),
        displayFeatures: [
          for (final feature in phone.displayFeatures)
            ui.DisplayFeature(
              bounds: Rect.fromLTRB(
                feature.bounds.left * k,
                feature.bounds.top * k,
                feature.bounds.right * k,
                feature.bounds.bottom * k,
              ),
              type: feature.type,
              state: feature.state,
            ),
        ],
      ),
      child: child,
    );
  }
}
