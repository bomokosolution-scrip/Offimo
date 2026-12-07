import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offimo/core.dart';
import 'package:offimo/main.dart';

void main() {
  testWidgets('l’onboarding s’affiche', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildTheme(webFonts: false), home: const OnboardingScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Passer'), findsOneWidget);
  });
}
