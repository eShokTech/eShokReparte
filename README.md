# eShokReparte

Plataforma del ecosistema eShok para coordinar pedidos y entregas entre proveedores, clientes y repartidores verificados.

## Principios

- La seguridad y la confianza son requisitos del producto, no complementos.
- No existe alta automática de repartidores externos: cada solicitud debe pasar por verificación y aprobación de eShokReparte.
- Los repartidores internos pertenecen a un proveedor y son administrados por ese proveedor.
- Las redes externa e interna se mantienen separadas en permisos, asignación, responsabilidad operativa e historial.
- Cada pedido, asignación, cambio de estado, evidencia e incidencia debe quedar auditado.
- La ubicación se comparte solo durante una entrega activa y con permisos explícitos.
- La información personal y los documentos de identidad requieren acceso restringido, cifrado, retención limitada y trazabilidad de consultas.
- Los proveedores deben poder conocer el estado de verificación del repartidor antes de confiarle una entrega.

## Componentes previstos

1. **App Android de repartidores:** registro, verificación, disponibilidad, ofertas/asignaciones, navegación, estados de entrega y evidencias.
2. **Portal de proveedores:** creación de pedidos, asignación, seguimiento, gestión de repartidores propios e incidencias.
3. **Consola de operaciones eShokReparte:** revisión de solicitudes, verificación, aprobaciones, suspensión, auditoría y resolución de incidencias.
4. **Backend central:** identidad, organizaciones, pedidos, asignaciones, ubicación, notificaciones, evidencias, reputación y pagos/liquidaciones.
5. **Integración eShokFix/eShokProveedor:** pedidos comerciales, inventario disponible, estado de entrega y trazabilidad.

## Tipos de repartidor

### Externo verificado por eShokReparte
Persona independiente que solicita incorporarse a la red. No puede recibir pedidos hasta completar la validación documental y de identidad, revisión de actividad/referencias, aceptación de términos y aprobación humana. La aprobación puede suspenderse o revocarse con registro de motivo y mecanismo de aclaración.

### Interno de proveedor
Empleado o colaborador de un establecimiento. El proveedor lo registra, administra y puede asignarle entregas de su propia operación. No se convierte automáticamente en repartidor externo ni accede a pedidos de otros proveedores.

## Estado inicial

Repositorio recién creado. La selección de frameworks, proveedor de mapas, servicios de notificaciones, pagos y despliegue debe documentarse antes de comprometer integraciones irreversibles.
