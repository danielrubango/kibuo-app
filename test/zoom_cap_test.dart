import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/ui/theme/zoom_cap.dart';

/// kibuo never shows itself larger than 115 % of its normal size, whether the
/// phone enlarges its text, its display, or both; smaller, it follows the
/// phone (owner, 4 December 2026).
void main() {
  // The emulator: 420 dpi at Android's normal display size, 540 at its largest.
  const normal = 420 / 160;

  /// How much larger than normal kibuo's text is drawn, display included.
  double whole(Zoom zoom) => zoom.pixelRatio / normal * zoom.maxTextScale;

  test('at the normal display size, only the text grows, up to 115 %', () {
    final zoom = Zoom.of(phoneRatio: normal, normalRatio: normal);
    expect(zoom.pixelRatio, normal);
    expect(zoom.maxTextScale, closeTo(1.15, 1e-9));
  });

  test('the largest display size stops at 115 %, the text with it', () {
    final zoom = Zoom.of(phoneRatio: 540 / 160, normalRatio: normal);
    expect(zoom.pixelRatio / normal, closeTo(1.15, 1e-9));
    expect(whole(zoom), closeTo(1.15, 1e-9));
  });

  test('a display a little larger keeps its size, the text grows the rest', () {
    final zoom = Zoom.of(phoneRatio: 460 / 160, normalRatio: normal);
    expect(zoom.pixelRatio, 460 / 160);
    expect(whole(zoom), closeTo(1.15, 1e-9));
  });

  test('a smaller display follows the phone', () {
    final zoom = Zoom.of(phoneRatio: 357 / 160, normalRatio: normal);
    expect(zoom.pixelRatio, 357 / 160);
    expect(whole(zoom), closeTo(1.15, 1e-9));
  });

  test('without the normal size (not Android), the text alone stops', () {
    final zoom = Zoom.of(phoneRatio: 3, normalRatio: null);
    expect(zoom.pixelRatio, 3);
    expect(zoom.maxTextScale, closeTo(1.15, 1e-9));
  });
}
