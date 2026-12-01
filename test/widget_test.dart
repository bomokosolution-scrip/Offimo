import 'package:flutter_test/flutter_test.dart';
import 'package:offimo/main.dart';

void main() {
  testWidgets('affiche l’onboarding puis l’écran de bienvenue', (tester) async {
    await tester.pumpWidget(const OffimoApp(webFonts: false));
    expect(find.text('Passer'), findsOneWidget);
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue sur OFFIMO'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
