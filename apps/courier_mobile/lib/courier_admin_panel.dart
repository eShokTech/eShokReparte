import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'data/reparte_api.dart';

class CourierAdminPanel extends StatefulWidget {
  const CourierAdminPanel({
    required this.api,
    required this.token,
    required this.onLogout,
    super.key,
  });

  final ReparteApi api;
  final String token;
  final VoidCallback onLogout;

  @override
  State<CourierAdminPanel> createState() => _CourierAdminPanelState();
}

class _CourierAdminPanelState extends State<CourierAdminPanel> {
  static const _statuses = <String, String>{
    'submitted': 'Nuevas solicitudes',
    'under_review': 'En revisión',
    'needs_information': 'Falta información',
    'approved': 'Aprobados',
    'rejected': 'Rechazados',
    'suspended': 'Suspendidos',
    'revoked': 'Revocados',
  };

  String _status = 'submitted';
  String _search = '';
  late Future<List<Map<String, dynamic>>> _couriers;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _couriers = widget.api.adminCouriers(widget.token, status: _status, search: _search);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _couriers;
  }

  Future<String?> _askNote(String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Observaciones para el repartidor',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Continuar')),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _reviewProfile(Map<String, dynamic> profile, String status) async {
    final id = profile['id'] as String;
    final note = status == 'approved' ? null : await _askNote(switch (status) {
      'rejected' => 'Rechazar solicitud',
      'suspended' => 'Suspender repartidor',
      'revoked' => 'Revocar acceso',
      _ => 'Solicitar información',
    });
    if (status != 'approved' && note == null) return;
    setState(() => _busy.add(id));
    try {
      await widget.api.reviewCourier(
        token: widget.token,
        profileId: id,
        status: status,
        note: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'approved'
            ? 'Repartidor aprobado.'
            : status == 'rejected' ? 'Solicitud rechazada.'
            : status == 'suspended' ? 'Repartidor suspendido.'
            : status == 'revoked' ? 'Acceso revocado.'
            : 'Se solicitó información adicional.')),
      );
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _openAudit(Map<String, dynamic> profile) async {
    try {
      final events = await widget.api.adminCourierAudit(widget.token, profile['id'] as String);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * .72,
            child: Column(children: [
              const Padding(padding: EdgeInsets.all(16), child: Text('Historial de auditoría', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              Expanded(child: events.isEmpty
                ? const Center(child: Text('No hay eventos registrados.'))
                : ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final details = event['details'] as Map<String, dynamic>? ?? {};
                      return ListTile(
                        leading: const Icon(Icons.history_rounded),
                        title: Text((event['action'] as String? ?? 'Evento').replaceAll('.', ' · ')),
                        subtitle: Text('${event['created_at'] ?? ''}\\n${details.entries.map((entry) => '${entry.key}: ${entry.value}').join(' • ')}'),
                        isThreeLine: true,
                      );
                    },
                  )),
            ]),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _openDocumentFile(Map<String, dynamic> doc) async {
    final bytes = await widget.api.adminCourierDocumentFile(widget.token, doc['id'] as String);
    if (!mounted) return;
    final mime = doc['content_type'] as String? ?? '';
    if (mime.startsWith('image/')) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
        ),
      );
    } else if (mime == 'application/pdf') {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(doc['original_filename'] as String? ?? 'Documento PDF')),
          body: PdfViewer.data(bytes, sourceName: doc['original_filename'] as String? ?? 'document.pdf'),
        ),
      ));
    }
  }

  Future<void> _openDocuments(Map<String, dynamic> profile) async {
    final profileId = profile['id'] as String;
    final docsFuture = widget.api.adminCourierDocuments(widget.token, profileId);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: docsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) {
                return const SizedBox(height: 180, child: Center(child: Text('No se pudieron cargar los documentos.')));
              }
              final docs = snapshot.data ?? const [];
              if (docs.isEmpty) return const SizedBox(height: 180, child: Center(child: Text('Aún no hay documentos cargados.')));
              return SizedBox(
                height: MediaQuery.of(context).size.height * 0.72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Expediente del repartidor', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final id = doc['id'] as String;
                          final type = (doc['verification_type'] as String? ?? 'documento').replaceAll('_', ' ');
                          final status = doc['status'] as String? ?? 'pending';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon((doc['content_type'] as String? ?? '').startsWith('image/') ? Icons.image_outlined : Icons.picture_as_pdf_outlined),
                            title: Text(type, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${doc['original_filename'] ?? 'Archivo'} • ${status == 'approved' ? 'Aprobado' : status == 'rejected' ? 'Rechazado' : status == 'needs_information' ? 'Requiere información' : 'Pendiente'}'),
                            onTap: () async {
                              try {
                                await _openDocumentFile(doc);
                              } on ApiException catch (error) {
                                if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(error.message)));
                              }
                            },
                            trailing: status == 'approved'
                                ? const Icon(Icons.verified_rounded, color: Colors.green)
                                : PopupMenuButton<String>(
                                    tooltip: 'Revisar documento',
                                    onSelected: (value) async {
                                      final note = value == 'approved' ? null : await _askNote('Observaciones del documento');
                                      if (value != 'approved' && note == null) return;
                                      try {
                                        await widget.api.reviewCourierDocument(
                                          token: widget.token,
                                          documentId: id,
                                          status: value,
                                          note: note,
                                        );
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Documento actualizado.')),
                                        );
                                        Navigator.pop(sheetContext);
                                        await _openDocuments(profile);
                                      } on ApiException catch (error) {
                                        if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(error.message)));
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'approved', child: Text('Aprobar')),
                                      PopupMenuItem(value: 'rejected', child: Text('Rechazar')),
                                      PopupMenuItem(value: 'needs_information', child: Text('Pedir corrección')),
                                    ],
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _vehicleLabel(String? value) => switch (value) {
    'motorcycle' => 'Motocicleta',
    'bicycle' => 'Bicicleta',
    'car' => 'Automóvil',
    'van' => 'Camioneta',
    'walking' => 'A pie',
    _ => 'Sin especificar',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración eShokReparte', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'Actualizar', onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
          IconButton(tooltip: 'Cerrar sesión', onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Revisión de repartidores', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Revisa el expediente y valida cada documento antes de aprobar una solicitud.', style: TextStyle(color: Color(0xFF716B7A))),
            const SizedBox(height: 18),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre, teléfono, ciudad o placas',
                prefixIcon: Icon(Icons.search_rounded),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() { _search = value; _load(); }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Filtrar solicitudes', border: OutlineInputBorder()),
              items: _statuses.entries.map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value))).toList(),
              onChanged: (value) {
                if (value != null) setState(() { _status = value; _load(); });
              },
            ),
            const SizedBox(height: 14),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _couriers,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
                if (snapshot.hasError) return const Text('No se pudieron cargar las solicitudes. Verifica la conexión y los permisos de administrador.');
                final profiles = snapshot.data ?? const [];
                if (profiles.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(22), child: Center(child: Text('No hay solicitudes en este filtro.'))));
                return Column(
                  children: profiles.map((profile) {
                    final id = profile['id'] as String;
                    final busy = _busy.contains(id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const CircleAvatar(child: Icon(Icons.delivery_dining_rounded)),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(profile['display_name'] as String? ?? 'Repartidor', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), Text('Solicitud ${id.substring(0, 8)}', style: const TextStyle(fontSize: 11, color: Color(0xFF716B7A)))])),
                              Text(_vehicleLabel(profile['vehicle_type'] as String?)),
                            ]),
                            const SizedBox(height: 12),
                            Text('Teléfono: ${profile['phone_e164'] ?? 'No disponible'}'),
                            Text('${profile['address'] ?? 'Domicilio pendiente'}, ${profile['city'] ?? ''}, ${profile['state'] ?? ''}'),
                            Text('Contacto de emergencia: ${profile['emergency_contact_name'] ?? 'No indicado'} • ${profile['emergency_contact_phone'] ?? 'Sin teléfono'}'),
                            const SizedBox(height: 12),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              OutlinedButton.icon(
                                onPressed: () => _openDocuments(profile),
                                icon: const Icon(Icons.folder_open_outlined),
                                label: const Text('Expediente'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openAudit(profile),
                                icon: const Icon(Icons.history_rounded),
                                label: const Text('Auditoría'),
                              ),
                            ]),
                            if (_status == 'approved') ...[
                              const Divider(),
                              Wrap(spacing: 8, children: [
                                OutlinedButton.icon(
                                  onPressed: busy ? null : () => _reviewProfile(profile, 'suspended'),
                                  icon: const Icon(Icons.pause_circle_outline),
                                  label: const Text('Suspender'),
                                ),
                                TextButton(
                                  onPressed: busy ? null : () => _reviewProfile(profile, 'revoked'),
                                  child: const Text('Revocar'),
                                ),
                              ]),
                            ],
                            if (_status == 'suspended') ...[
                              const Divider(),
                              FilledButton.icon(
                                onPressed: busy ? null : () => _reviewProfile(profile, 'approved'),
                                icon: const Icon(Icons.restart_alt_rounded),
                                label: const Text('Reactivar repartidor'),
                              ),
                            ],
                            if (_status == 'submitted' || _status == 'under_review' || _status == 'needs_information') ...[
                              const Divider(),
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                FilledButton.icon(
                                  onPressed: busy ? null : () => _reviewProfile(profile, 'approved'),
                                  icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.verified_outlined),
                                  label: const Text('Aprobar'),
                                ),
                                OutlinedButton(
                                  onPressed: busy ? null : () => _reviewProfile(profile, 'needs_information'),
                                  child: const Text('Pedir información'),
                                ),
                                TextButton(
                                  onPressed: busy ? null : () => _reviewProfile(profile, 'rejected'),
                                  child: const Text('Rechazar'),
                                ),
                              ]),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
