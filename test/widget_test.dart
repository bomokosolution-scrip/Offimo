import 'package:flutter_test/flutter_test.dart';
import 'package:offimo/main.dart';

void main() {
  testWidgets('shows OFFIMO welcome screen', (tester) async {
    await tester.pumpWidget(const OffimoApp());
    expect(find.text('Bienvenue sur OFFIMO'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
