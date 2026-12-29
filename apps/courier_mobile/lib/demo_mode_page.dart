import 'package:material_ui/material_ui.dart';

class DemoModePage extends StatefulWidget {
  const DemoModePage({required this.isAdmin, required this.onLogout, super.key});
  final bool isAdmin;
  final Future<void> Function() onLogout;

  @override
  State<DemoModePage> createState() => _DemoModePageState();
}

class _DemoModePageState extends State<DemoModePage> {
  static String applicationStatus = 'submitted';
  static String deliveryStatus = 'assigned';
  static bool courierAvailable = true;

  String get _applicationLabel => switch (applicationStatus) {
    'approved' => 'Aprobado',
    'rejected' => 'Rechazado',
    'needs_information' => 'Requiere información',
    _ => 'Nueva solicitud',
  };

  String get _deliveryLabel => switch (deliveryStatus) {
    'assigned' => 'Pedido asignado',
    'picked_up' => 'Pedido recogido',
    'in_transit' => 'En camino',
    'delivered' => 'Entregado',
    _ => 'Pedido asignado',
  };

  void _changeDelivery(String next) {
    setState(() => deliveryStatus = next);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Estado actualizado: $_deliveryLabel')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'Administración demo' : 'Repartidor demo'),
        actions: [
          IconButton(
            tooltip: 'Cerrar demostración',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            color: const Color(0xFFEDE6FA),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.science_outlined, color: Color(0xFF6C4AB6), size: 30),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Demostración sin servidor', style: TextStyle(fontWeight: FontWeight.w800)),
                        SizedBox(height: 4),
                        Text('Los cambios son ficticios y se guardan únicamente mientras esta app permanece abierta.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (widget.isAdmin) ...[
            const Text('Consola de operaciones', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Revisa una solicitud de ejemplo y prueba las decisiones administrativas.'),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      CircleAvatar(child: Icon(Icons.delivery_dining)),
                      SizedBox(width: 12),
                      Expanded(child: Text('Carlos Hernández', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                    ]),
                    const SizedBox(height: 12),
                    const Text('Teléfono: +52 899 123 4567'),
                    const Text('Vehículo: Motocicleta'),
                    const Text('Ciudad: Reynosa, Tamaulipas'),
                    const Text('Expediente: documentos ficticios de demostración'),
                    const SizedBox(height: 12),
                    Chip(label: Text(_applicationLabel)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton.icon(
                        onPressed: () => setState(() => applicationStatus = 'approved'),
                        icon: const Icon(Icons.verified_outlined),
                        label: const Text('Aprobar'),
                      ),
                      OutlinedButton(
                        onPressed: () => setState(() => applicationStatus = 'needs_information'),
                        child: const Text('Pedir información'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => applicationStatus = 'rejected'),
                        child: const Text('Rechazar'),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Historial de auditoría'),
                subtitle: Text('Estado actual de la solicitud: $_applicationLabel'),
              ),
            ),
          ] else ...[
            const Text('Hola, Carlos 👋', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Este es tu panel de repartidor de prueba.'),
            Card(
              child: SwitchListTile(
                value: courierAvailable,
                onChanged: (value) => setState(() => courierAvailable = value),
                title: const Text('Estoy disponible'),
                subtitle: Text(courierAvailable ? 'Puedes recibir pedidos demo.' : 'No recibirás pedidos de prueba.'),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Entrega asignada', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pedido #DEMO-1042', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    const SizedBox(height: 8),
                    const Text('Tienda: eShok Market'),
                    const Text('Recoger en: Blvd. Hidalgo 1200, Reynosa'),
                    const Text('Entregar en: Col. Las Fuentes, Reynosa'),
                    const SizedBox(height: 10),
                    Chip(label: Text(_deliveryLabel)),
                    const SizedBox(height: 8),
                    if (deliveryStatus == 'assigned')
                      FilledButton.icon(onPressed: () => _changeDelivery('picked_up'), icon: const Icon(Icons.inventory_2_outlined), label: const Text('Marcar recogido')),
                    if (deliveryStatus == 'picked_up')
                      FilledButton.icon(onPressed: () => _changeDelivery('in_transit'), icon: const Icon(Icons.navigation_outlined), label: const Text('Iniciar entrega')),
                    if (deliveryStatus == 'in_transit')
                      FilledButton.icon(onPressed: () => _changeDelivery('delivered'), icon: const Icon(Icons.check_circle_outline), label: const Text('Marcar entregado')),
                    if (deliveryStatus == 'delivered')
                      const Text('¡Entrega completada! Puedes cerrar sesión y volver a empezar la demo.'),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
