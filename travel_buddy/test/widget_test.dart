import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:travel_buddy/main.dart';

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    // Build the app and trigger a frame.
    await tester.pumpWidget(const TravelBuddyApp());

    // If we get here, the widget tree built successfully.
    // A minimal smoke test — confirms the app starts without throwing.
    expect(tester.takeException(), isNull);
  });
}