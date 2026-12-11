import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/tips.dart';

class FakeStore implements TipStore {
  bool isAvailable = true;
  List<TipProduct> list = const [
    TipProduct('tip_small', '€1.99'),
    TipProduct('tip_medium', '€4.99'),
    TipProduct('tip_large', '€9.99'),
  ];
  TipEvent result = TipEvent.thanks;
  final bought = <String>[];
  final _events = StreamController<TipEvent>.broadcast();

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<List<TipProduct>> products() async => list;

  @override
  Future<void> buy(String id) async {
    bought.add(id);
    _events.add(result);
  }

  @override
  Stream<TipEvent> get events => _events.stream;
}

void main() {
  late FakeStore store;
  setUp(() => TipJar.store = store = FakeStore());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: TipsPage()));
    await tester.pumpAndSettle();
  }

  testWidgets('not installed from Google Play: explains, no buttons', (
    tester,
  ) async {
    store.isAvailable = false;
    await open(tester);
    expect(find.textContaining('installed from Google Play'), findsOneWidget);
    expect(find.text('€1.99'), findsNothing);
  });

  testWidgets('shows the three tips with Play prices; a tip says thanks', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Small tip'), findsOneWidget);
    expect(find.text('€4.99'), findsOneWidget);
    expect(find.text('Large tip'), findsOneWidget);

    await tester.tap(find.text('€4.99'));
    await tester.pumpAndSettle();
    expect(store.bought, ['tip_medium']);
    expect(find.text('Thank you for supporting PersoTrain!'), findsOneWidget);
  });

  testWidgets('a failed payment says so; tips not set up yet', (tester) async {
    store.result = TipEvent.failed;
    await open(tester);
    await tester.tap(find.text('€1.99'));
    await tester.pumpAndSettle();
    expect(find.text('The payment did not go through.'), findsOneWidget);

    store.list = const [];
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.text('Tips are not available right now.'), findsOneWidget);
  });
}
