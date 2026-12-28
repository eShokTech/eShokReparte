import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_reparte_courier/main.dart';

void main() {
  testWidgets('shows courier registration and login choices', (tester) async {
    await tester.pumpWidget(const EShokReparteApp());

    // The startup screen contains an indeterminate progress indicator, so
    // pumpAndSettle would wait forever. Advance frames without waiting for
    // every animation in the widget tree to stop.
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Únete a la ruta.'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
