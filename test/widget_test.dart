// Basic widget test for Aurora Flutter app.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:aurora_music/main.dart' as app;

void main() {
  testWidgets('App starts without crashing', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const app.AuroraApp());

    // Verify the app builds without error.
    expect(find.byType(app.AuroraApp), findsOneWidget);
  });
}