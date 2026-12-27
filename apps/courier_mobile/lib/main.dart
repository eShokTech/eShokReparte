import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EShokReparteApp());
}

class EShokReparteApp extends StatelessWidget {
  const EShokReparteApp({super.key});

  static const brand = Color(0xFF6C4AB6);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'eShokReparte',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF7F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F6FA),
          foregroundColor: Color(0xFF211B2B),
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFEAE6F0)),
          ),
        ),
      ),
      home: const CourierWelcomePage(),
    );
  }
}

class CourierWelcomePage extends StatelessWidget {
  const CourierWelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'eShokReparte',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 32),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE6FA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.delivery_dining_rounded,
                    color: EShokReparteApp.brand,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Tus entregas, bajo control.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        height: 1.12,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Una plataforma para repartidores verificados, '
                  'proveedores y entregas con seguimiento responsable.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF716B7A),
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 28),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          color: EShokReparteApp.brand,
                          size: 28,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Primero, confianza y seguridad',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'La activación de repartidores externos '
                                'requiere verificación y aprobación. '
                                'La ubicación solo se utilizará durante '
                                'entregas activas y autorizadas.',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Versión inicial de la aplicación',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF898391),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
