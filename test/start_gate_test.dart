import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/ui/start/start_entrance.dart';
import 'package:kibuo/ui/start/start_screen.dart';

/// The start (PRODUCT: Démarrage, revu le 29 novembre 2026): the first
/// screen is built under the logo, which leaves only once that screen shows
/// its figures, so Accueil never appears empty.
void main() {
  late BuildContext first;

  Future<void> start(WidgetTester tester, Future<void> ready) =>
      tester.pumpWidget(
        MaterialApp(
          home: StartGate(
            minimum: Duration.zero,
            ready: ready,
            child: Builder(
              builder: (context) {
                first = context;
                return const Text('Accueil');
              },
            ),
          ),
        ),
      );

  testWidgets('the logo stays until the first screen has its figures', (
    tester,
  ) async {
    final opened = Completer<void>();
    await start(tester, opened.future);
    await tester.pump();
    expect(find.text('Accueil'), findsNothing, reason: 'data not open yet');

    opened.complete();
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    // Built under the logo, which waits for it.
    expect(find.text('Accueil'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StartScreen), findsOneWidget);

    StartEntrance.tellReady(first);
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsNothing);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('a first screen that never says it is ready holds the logo '
      '8 s at most', (tester) async {
    await start(tester, Future.value());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 7900));
    expect(find.byType(StartScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsNothing);
    expect(find.text('Accueil'), findsOneWidget);
  });
}
