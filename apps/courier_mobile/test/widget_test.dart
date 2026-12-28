import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_reparte_courier/data/reparte_api.dart';
import 'package:eshok_reparte_courier/main.dart';

void main() {
  testWidgets('shows courier registration and login choices', (tester) async {
    final api = ReparteApi();
    addTearDown(api.close);

    // Test the authentication screen directly. The app root restores a
    // secure-storage session asynchronously, which is a platform-channel
    // concern unrelated to the registration/login screen itself.
    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          api: api,
          onAuthenticated: (token, displayName) async {},
        ),
      ),
    );

    expect(find.text('Únete a la ruta.'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
