import 'package:flutter_test/flutter_test.dart';
import 'package:offimo/main.dart';

void main() {
  testWidgets('chargement puis onboarding puis bienvenue', (tester) async {
    await tester.pumpWidget(const OffimoApp(webFonts: false));
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Passer'), findsOneWidget);
    await tester.tap(find.text('Passer'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Bienvenue sur OFFIMO'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
