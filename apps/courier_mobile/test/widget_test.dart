import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_reparte_courier/main.dart';

void main() {
  testWidgets('shows the eShokReparte welcome screen', (tester) async {
    await tester.pumpWidget(const EShokReparteApp());

    expect(find.text('eShokReparte'), findsOneWidget);
    expect(find.text('Tus entregas, bajo control.'), findsOneWidget);
    expect(find.text('Primero, confianza y seguridad'), findsOneWidget);
  });
}
