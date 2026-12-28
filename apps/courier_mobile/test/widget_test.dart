import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_reparte_courier/main.dart';

void main() {
  testWidgets('shows courier registration and login choices', (tester) async {
    await tester.pumpWidget(const EShokReparteApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Únete a la ruta.'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
