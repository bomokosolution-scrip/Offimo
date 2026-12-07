import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offimo/main.dart';

void main() {
  testWidgets('onboarding puis écran de bienvenue', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    expect(find.text('Passer'), findsOneWidget);
    await tester.tap(find.text('Passer'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Bienvenue sur OFFIMO'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
