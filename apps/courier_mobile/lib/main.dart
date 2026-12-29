import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'data/reparte_api.dart';
import 'courier_profile_panel.dart';
import 'courier_admin_panel.dart';
import 'demo_mode_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EShokReparteApp());
}

class EShokReparteApp extends StatefulWidget {
  const EShokReparteApp({super.key});

  static const brand = Color(0xFF6C4AB6);

  @override
  State<EShokReparteApp> createState() => _EShokReparteAppState();
}

class _EShokReparteAppState extends State<EShokReparteApp> {
  final ReparteApi _api = ReparteApi();
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'courier_access_token';
  String? _token;
  String _displayName = '';
  bool _restoringSession = true;
  Future<bool>? _adminAccess;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token != null && token.startsWith('demo-')) {
        if (!mounted) return;
        setState(() {
          _token = token;
          _displayName = token == 'demo-admin' ? 'Administrador demo' : 'Repartidor demo';
          _adminAccess = Future.value(token == 'demo-admin');
        });
      } else if (token != null && token.isNotEmpty) {
        try {
          final user = await _api.currentUser(token);
          if (!mounted) return;
          setState(() {
            _token = token;
            _displayName = user['display_name'] as String? ?? 'Repartidor';
            _adminAccess = _checkAdmin(token);
          });
        } on ApiException catch (error) {
          if (error.statusCode == 401) {
            await _storage.delete(key: _tokenKey);
          } else if (mounted) {
            setState(() {
              _token = token;
              _displayName = 'Repartidor';
            });
          }
        } on SocketException {
          if (mounted) {
            setState(() {
              _token = token;
              _displayName = 'Repartidor';
            });
          }
        }
      }
    } catch (_) {
      // A storage failure must not crash startup. The user can sign in again.
    } finally {
      if (mounted) setState(() => _restoringSession = false);
    }
  }

  Future<bool> _checkAdmin(String token) async {
    try {
      await _api.adminCouriers(token);
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 403) return false;
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _authenticated(String token, String displayName) async {
    await _storage.write(key: _tokenKey, value: token);
    if (!mounted) return;
    setState(() {
      _token = token;
      _displayName = displayName;
      _adminAccess = token.startsWith('demo-')
          ? Future.value(token == 'demo-admin')
          : _checkAdmin(token);
    });
  }

  Future<void> _logout() async {
    await _storage.delete(key: _tokenKey);
    if (!mounted) return;
    setState(() {
      _token = null;
      _displayName = '';
      _adminAccess = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: EShokReparteApp.brand,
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
      home: _restoringSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _token == null
              ? AuthPage(api: _api, onAuthenticated: _authenticated)
              : _token!.startsWith('demo-')
                  ? DemoModePage(
                      isAdmin: _token == 'demo-admin',
                      onLogout: _logout,
                    )
                  : FutureBuilder<bool>(
                  future: _adminAccess ??= _checkAdmin(_token!),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(body: Center(child: CircularProgressIndicator()));
                    }
                    if (snapshot.data == true) {
                      return CourierAdminPanel(api: _api, token: _token!, onLogout: _logout);
                    }
                    return CourierDashboard(
                      api: _api,
                      token: _token!,
                      displayName: _displayName,
                      onLogout: _logout,
                    );
                  },
                ),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({
    required this.api,
    required this.onAuthenticated,
    super.key,
  });

  final ReparteApi api;
  final Future<void> Function(String token, String displayName) onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  static const _demoMode = bool.fromEnvironment('ESHOK_DEMO_MODE');
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController(text: '+52');
  final _password = TextEditingController();
  bool _registerMode = true;
  String _vehicleType = 'motorcycle';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _demoLogin({required bool admin}) async {
    setState(() { _busy = true; _error = null; });
    try {
      await widget.onAuthenticated(
        admin ? 'demo-admin' : 'demo-courier',
        admin ? 'Administrador demo' : 'Repartidor demo',
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo abrir la demostración local.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = _registerMode
          ? await widget.api.register(
              phone: _phone.text.replaceAll(RegExp(r'\s+'), ''),
              name: _name.text.trim(),
              password: _password.text,
              vehicleType: _vehicleType,
            )
          : await widget.api.login(
              phone: _phone.text.replaceAll(RegExp(r'\s+'), ''),
              password: _password.text,
            );
      final user = result['user'] as Map<String, dynamic>;
      await widget.onAuthenticated(
        result['access_token'] as String,
        user['display_name'] as String,
      );
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    } on SocketException {
      setState(() {
        _error = 'No se pudo conectar con eShokReparte. Verifica la dirección del servidor.';
      });
    } catch (_) {
      setState(() => _error = 'Ocurrió un error inesperado. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
              children: [
                Container(
                  width: 76,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE6FA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Image.asset(
                    'assets/brand/eshok-reparte.png',
                    width: 68,
                    height: 68,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  _registerMode ? 'Únete a la ruta.' : 'Qué bueno verte.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  _registerMode
                      ? 'Crea tu cuenta de repartidor. Tu perfil pasará por revisión antes de recibir entregas.'
                      : 'Inicia sesión para consultar tu perfil de repartidor.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF716B7A),
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 24),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Crear cuenta')),
                    ButtonSegment(value: false, label: Text('Iniciar sesión')),
                  ],
                  selected: {_registerMode},
                  onSelectionChanged: _busy
                      ? null
                      : (selection) => setState(() {
                            _registerMode = selection.first;
                            _error = null;
                          }),
                ),
                if (_demoMode) ...[
                  Card(
                    color: const Color(0xFFEDE6FA),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.science_outlined, color: EShokReparteApp.brand),
                              SizedBox(width: 8),
                              Text('Modo demostración', style: TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text('Usa cuentas ficticias. No necesitas vehículo ni documentos reales.'),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _demoLogin(admin: true),
                            icon: const Icon(Icons.admin_panel_settings_outlined),
                            label: const Text('Entrar como administrador demo'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _demoLogin(admin: false),
                            icon: const Icon(Icons.delivery_dining_outlined),
                            label: const Text('Entrar como repartidor demo'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const SizedBox(height: 20),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      if (_registerMode) ...[
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) => (value == null || value.trim().length < 2)
                              ? 'Escribe tu nombre'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _vehicleType,
                          decoration: const InputDecoration(
                            labelText: 'Tipo de vehículo',
                            prefixIcon: Icon(Icons.delivery_dining_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'motorcycle', child: Text('Motocicleta')),
                            DropdownMenuItem(value: 'bicycle', child: Text('Bicicleta')),
                            DropdownMenuItem(value: 'car', child: Text('Automóvil')),
                            DropdownMenuItem(value: 'van', child: Text('Camioneta')),
                            DropdownMenuItem(value: 'walking', child: Text('A pie')),
                          ],
                          onChanged: _busy ? null : (value) { if (value != null) setState(() => _vehicleType = value); },
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono con código de país',
                          hintText: '+52 899 123 4567',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final phone = value?.replaceAll(RegExp(r'\s+'), '') ?? '';
                          return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)
                              ? null
                              : 'Usa formato internacional, por ejemplo +528991234567';
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: Icon(Icons.lock_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => (value == null ||
                                value.isEmpty ||
                                (_registerMode && value.length < 10))
                            ? (_registerMode
                                ? 'Usa al menos 10 caracteres'
                                : 'Escribe tu contraseña')
                            : null,
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEDEA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFF9B3026)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_registerMode ? 'Crear mi cuenta' : 'Entrar'),
                ),
                const SizedBox(height: 20),
                const _TrustNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CourierDashboard extends StatefulWidget {
  const CourierDashboard({
    required this.api,
    required this.token,
    required this.displayName,
    required this.onLogout,
    super.key,
  });

  final ReparteApi api;
  final String token;
  final String displayName;
  final Future<void> Function() onLogout;

  @override
  State<CourierDashboard> createState() => _CourierDashboardState();
}

class _CourierDashboardState extends State<CourierDashboard> {
  late Future<Map<String, dynamic>> _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.api.courierProfile(widget.token);
  }

  Future<void> _refresh() async {
    final next = widget.api.courierProfile(widget.token);
    setState(() => _profile = next);
    await next;
  }

  bool _availabilityBusy = false;
  bool _submitBusy = false;
  int _deliveryPanelVersion = 0;
  String? _availabilityError;

  Future<void> _submitForReview() async {
    setState(() { _submitBusy = true; _availabilityError = null; });
    try {
      final updated = await widget.api.submitProfile(widget.token);
      if (mounted) setState(() => _profile = Future.value(updated));
    } on ApiException catch (error) {
      if (mounted) setState(() => _availabilityError = error.message);
    } on SocketException {
      if (mounted) setState(() => _availabilityError = 'No se pudo conectar con el servidor.');
    } finally {
      if (mounted) setState(() => _submitBusy = false);
    }
  }

  Future<void> _setAvailability(bool available) async {
    setState(() {
      _availabilityBusy = true;
      _availabilityError = null;
    });
    try {
      final updated = await widget.api.updateAvailability(widget.token, available);
      if (!mounted) return;
      setState(() {
        _profile = Future.value(updated);
        _deliveryPanelVersion++;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(available ? 'Ahora estás disponible.' : 'Te desconectaste correctamente.')),
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _availabilityError = error.message);
    } on SocketException {
      if (mounted) setState(() => _availabilityError = 'No se pudo conectar con el servidor.');
    } catch (_) {
      if (mounted) setState(() => _availabilityError = 'No se pudo actualizar tu disponibilidad.');
    } finally {
      if (mounted) setState(() => _availabilityBusy = false);
    }
  }

  String _verificationLabel(String? status) => switch (status) {
        'draft' => 'Registro iniciado',
        'submitted' => 'Solicitud enviada',
        'under_review' => 'En revisión',
        'needs_information' => 'Falta información',
        'approved' => 'Verificado',
        'rejected' => 'No aprobado',
        'suspended' => 'Suspendido',
        'revoked' => 'Revocado',
        _ => 'Estado no disponible',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('eShokReparte', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Hola, ${widget.displayName.split(' ').first}.',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Este es el estado actual de tu perfil de repartidor.',
              style: TextStyle(color: Color(0xFF716B7A)),
            ),
            const SizedBox(height: 22),
            FutureBuilder<Map<String, dynamic>>(
              future: _profile,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ));
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 36),
                          const SizedBox(height: 10),
                          const Text('No pudimos cargar tu perfil.'),
                          TextButton(onPressed: _refresh, child: const Text('Reintentar')),
                        ],
                      ),
                    ),
                  );
                }
                final profile = snapshot.data!;
                final status = profile['verification_status'] as String?;
                final approved = status == 'approved';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              approved ? Icons.verified_rounded : Icons.pending_actions_rounded,
                              color: approved ? Colors.green : EShokReparteApp.brand,
                              size: 30,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _verificationLabel(status),
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          approved
                              ? 'Tu perfil está aprobado. Puedes activar tu disponibilidad cuando estés listo para trabajar.'
                              : 'Aún no puedes recibir entregas. El equipo debe revisar y aprobar tu perfil.',
                          style: const TextStyle(height: 1.45),
                        ),
                        const Divider(height: 28),
                        const _InfoRow(label: 'Tipo de cuenta', value: 'Repartidor externo'),
                        _InfoRow(
                          label: 'Vehículo',
                          value: (profile['vehicle_type'] as String?) ?? 'Sin especificar',
                        ),
                        _InfoRow(
                          label: 'Disponibilidad',
                          value: profile['availability'] == 'available' ? 'Disponible' : 'Desconectado',
                        ),
                        const SizedBox(height: 14),
                        if (status == 'draft' || status == 'needs_information' || status == 'rejected')
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _submitBusy ? null : _submitForReview,
                              icon: _submitBusy
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.send_rounded),
                              label: const Text('Enviar perfil a revisión'),
                            ),
                          ),
                        if (_availabilityError != null) ...[
                          Text(_availabilityError!, style: const TextStyle(color: Color(0xFFB3261E))),
                          const SizedBox(height: 8),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: approved && !_availabilityBusy
                                ? () => _setAvailability(profile['availability'] != 'available')
                                : null,
                            icon: _availabilityBusy
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : Icon(profile['availability'] == 'available' ? Icons.pause_circle_outline : Icons.play_circle_outline),
                            label: Text(profile['availability'] == 'available' ? 'Desconectarme' : 'Conectarme'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            FutureBuilder<Map<String, dynamic>>(
              future: _profile,
              builder: (context, profileSnapshot) {
                if (!profileSnapshot.hasData) return const SizedBox.shrink();
                return CourierProfilePanel(
                  api: widget.api,
                  token: widget.token,
                  profile: profileSnapshot.data!,
                  onSaved: _refresh,
                );
              },
            ),
            const SizedBox(height: 18),
            CourierDeliveriesPanel(
              key: ValueKey(_deliveryPanelVersion),
              api: widget.api,
              token: widget.token,
            ),
            const SizedBox(height: 18),
            const _TrustNote(),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF716B7A)))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _TrustNote extends StatelessWidget {
  const _TrustNote();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_outlined, color: EShokReparteApp.brand, size: 26),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tu seguridad importa. Los repartidores externos requieren verificación y aprobación antes de recibir pedidos. La ubicación se utilizará únicamente durante entregas activas y autorizadas.',
                style: TextStyle(height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class CourierDeliveriesPanel extends StatefulWidget {
  const CourierDeliveriesPanel({
    required this.api,
    required this.token,
    super.key,
  });

  final ReparteApi api;
  final String token;

  @override
  State<CourierDeliveriesPanel> createState() => _CourierDeliveriesPanelState();
}

class _CourierDeliveriesPanelState extends State<CourierDeliveriesPanel> {
  late Future<List<Map<String, dynamic>>> _available;
  late Future<List<Map<String, dynamic>>> _mine;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _available = widget.api.availableDeliveries(widget.token);
    _mine = widget.api.myDeliveries(widget.token);
  }

  Future<void> _refresh() async {
    setState(_reload);
    await Future.wait([_available, _mine]);
  }

  Future<void> _accept(Map<String, dynamic> order) async {
    final id = order['id'] as String;
    setState(() => _busy.add(id));
    try {
      await widget.api.acceptDelivery(widget.token, id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entrega aceptada. ¡Vamos a la ruta!')),
      );
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _uploadProof(String assignmentId) async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) throw const ApiException('No se pudo leer la fotografía.');
      if (bytes.length > 8 * 1024 * 1024) throw const ApiException('La fotografía supera 8 MB.');
      final ext = (file.extension ?? '').toLowerCase();
      final mime = switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'application/octet-stream',
      };
      await widget.api.uploadDeliveryProof(
        token: widget.token,
        assignmentId: assignmentId,
        filename: file.name,
        bytes: bytes,
        mimeType: mime,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evidencia fotográfica guardada.')));
        await _refresh();
      }
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo cargar la evidencia.')));
    }
  }

  Future<void> _advance(Map<String, dynamic> delivery) async {
    final assignmentId = delivery['assignment_id'] as String?;
    final current = delivery['assignment_status'] as String?;
    if (assignmentId == null || current == null) return;
    final next = switch (current) {
      'accepted' => 'picked_up',
      'picked_up' => 'in_transit',
      'in_transit' => 'delivered',
      _ => null,
    };
    if (next == null) return;
    setState(() => _busy.add(assignmentId));
    try {
      await widget.api.updateDeliveryStatus(widget.token, assignmentId, next);
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(assignmentId));
    }
  }

  Future<void> _reportIncident(String assignmentId) async {
    const reasons = <String, String>{
      'recipient_unavailable': 'Destinatario no disponible',
      'wrong_address': 'Dirección incorrecta',
      'damaged_package': 'Paquete dañado',
      'safety_concern': 'Problema de seguridad',
      'other': 'Otro problema',
    };
    final reason = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text('Reportar un problema', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ...reasons.entries.map((entry) => ListTile(
              title: Text(entry.value),
              onTap: () => Navigator.pop(context, entry.key),
            )),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy.add(assignmentId));
    try {
      await widget.api.reportDeliveryIncident(widget.token, assignmentId, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incidencia enviada al equipo de soporte.')),
      );
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(assignmentId));
    }
  }

  String _statusLabel(String? status) => switch (status) {
        'accepted' => 'Aceptada',
        'picked_up' => 'Paquete recogido',
        'in_transit' => 'En camino',
        'delivered' => 'Entregada',
        _ => 'Disponible',
      };

  String _nextLabel(String? status) => switch (status) {
        'accepted' => 'Confirmar recolección',
        'picked_up' => 'Iniciar traslado',
        'in_transit' => 'Marcar como entregada',
        _ => 'Sin acciones',
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Mis entregas', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'Actualizar entregas',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const Text('Pedidos disponibles y entregas en curso.', style: TextStyle(color: Color(0xFF716B7A))),
            const SizedBox(height: 12),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _mine,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return const Text('No se pudieron cargar tus entregas.');
                }
                final active = (snapshot.data ?? const [])
                    .where((item) => item['assignment_status'] != 'delivered')
                    .toList();
                if (active.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('EN CURSO', style: TextStyle(fontWeight: FontWeight.w800, color: EShokReparteApp.brand)),
                    ...active.map((delivery) {
                      final assignmentId = delivery['assignment_id'] as String? ?? '';
                      final status = delivery['assignment_status'] as String?;
                      final address = delivery['delivery_address'] as Map<String, dynamic>? ?? {};
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(child: Icon(Icons.local_shipping_outlined)),
                        title: Text('Entrega ${(delivery['external_reference'] as String?) ?? (delivery['id'] as String).substring(0, 8)}'),
                        subtitle: Text('${_statusLabel(status)} • ${address['label'] ?? address['address'] ?? 'Destino por confirmar'}'
                          '${delivery['proof_filename'] == null ? '' : '\\nEvidencia: ${delivery['proof_filename']}'}'),
                        trailing: _busy.contains(assignmentId)
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Reportar problema',
                                    onPressed: () => _reportIncident(assignmentId),
                                    icon: const Icon(Icons.report_problem_outlined),
                                  ),
                                  IconButton(
                                    tooltip: delivery['proof_filename'] == null ? 'Subir evidencia fotográfica' : 'Reemplazar evidencia',
                                    onPressed: () => _uploadProof(assignmentId),
                                    icon: Icon(delivery['proof_filename'] == null ? Icons.add_a_photo_outlined : Icons.photo_camera_back_outlined),
                                  ),
                                  IconButton(
                                    tooltip: _nextLabel(status),
                                    onPressed: status == 'in_transit' && delivery['proof_filename'] == null
                                        ? null
                                        : () => _advance(delivery),
                                    icon: const Icon(Icons.arrow_forward_rounded),
                                  ),
                                ],
                              ),
                      );
                    }),
                    const Divider(),
                  ],
                );
              },
            ),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _available,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return const Text('No se pudieron consultar los pedidos disponibles.');
                }
                final orders = snapshot.data ?? const [];
                if (orders.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No hay pedidos disponibles en este momento. Cuando estés conectado, aparecerán aquí.'),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PEDIDOS DISPONIBLES', style: TextStyle(fontWeight: FontWeight.w800, color: EShokReparteApp.brand)),
                    ...orders.map((order) {
                      final id = order['id'] as String;
                      final pickup = order['pickup_address'] as Map<String, dynamic>? ?? {};
                      final drop = order['delivery_address'] as Map<String, dynamic>? ?? {};
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
                        title: Text('Pedido ${(order['external_reference'] as String?) ?? id.substring(0, 8)}'),
                        subtitle: Text('Recoger: ${pickup['label'] ?? pickup['address'] ?? 'Dirección disponible al aceptar'}\nEntregar: ${drop['label'] ?? drop['address'] ?? 'Destino indicado en pedido'}'),
                        isThreeLine: true,
                        trailing: _busy.contains(id)
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : FilledButton(
                                onPressed: () => _accept(order),
                                child: const Text('Aceptar'),
                              ),
                      );
                    }),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
