# Arquitectura funcional de eShokReparte

## Límites de los sistemas

- **eShokReparte backend:** fuente de verdad para pedidos de entrega, asignaciones, estados, tracking, evidencias e incidencias.
- **App Android eShokReparte:** herramienta del repartidor. No decide quién está autorizado; consume permisos del backend.
- **eShokProveedor/eShokFixMobile:** experiencia del proveedor para publicar artículos, solicitar disponibilidad, crear pedidos y consultar entregas.
- **eShok App Manager:** autoridad existente de licencias, organizaciones, sucursales y dispositivos eShokFix. La integración de eShokReparte no debe convertir App Manager en el backend de tracking.
- **Portal de operaciones:** consola para personal autorizado de eShokReparte.

## Flujo comercial y de entrega

1. El proveedor publica catálogo, precio, disponibilidad y condiciones de entrega.
2. El comprador solicita una pieza/producto o el proveedor registra un pedido.
3. El proveedor confirma precio, disponibilidad y datos de recogida.
4. Se genera un pedido de entrega con origen, destino, instrucciones y valor declarado cuando aplique.
5. El proveedor elige su repartidor interno o solicita un repartidor externo verificado.
6. El backend valida que el repartidor esté aprobado, activo, dentro del ámbito correcto y disponible.
7. El repartidor acepta la asignación; se registra hora y responsable.
8. Se inicia tracking durante la entrega activa, con permisos y retención limitados.
9. Se registra recogida, tránsito, entrega o incidencia.
10. La entrega se cierra con evidencia apropiada y notificación al proveedor y comprador.

La comunicación por WhatsApp puede apoyar el contacto entre comprador y proveedor, pero no sustituye la confirmación del pedido, la asignación ni la auditoría de la entrega.

## Estados del pedido

- `draft`
- `awaiting_supplier_confirmation`
- `confirmed`
- `awaiting_courier`
- `assigned`
- `accepted`
- `picked_up`
- `in_transit`
- `delivered`
- `delivery_issue`
- `cancelled`
- `returned`

Cada transición debe validar actor, rol, estado anterior, organización y reglas de negocio. No aceptar estados arbitrarios enviados por el cliente móvil.

## Separación de redes

### Externos
- Pertenecen a la red de eShokReparte, no a un proveedor.
- Solo reciben pedidos de la red cuando su aprobación está vigente.
- La aprobación y suspensión las controla el equipo autorizado de eShokReparte.
- La reputación se calcula a partir de entregas verificadas y reportes resueltos.

### Internos
- Tienen un vínculo obligatorio con una organización proveedora.
- Solo pueden ser asignados a pedidos de esa organización, salvo autorización futura explícita.
- El proveedor administra sus cuentas, disponibilidad y asignaciones.
- No se presentan como verificados por eShokReparte en el mismo sentido que la red externa; se muestra claramente quién validó su alta.

## Pagos en la primera etapa

El primer alcance usa cobro manual en efectivo y corroboración registrada por las partes. No incluir cobros automáticos con tarjeta ni transferencias automáticas en esta etapa. Cada movimiento debe registrar importe, moneda, método, actor, hora, referencia y estado de corroboración. El estado de pago no debe confundirse con el estado de entrega.

## Componentes del backend

- Identidad y sesiones.
- Organizaciones y membresías.
- Perfil y verificación de repartidores.
- Catálogo y disponibilidad.
- Pedidos y asignaciones.
- Tracking y eventos de ubicación.
- Evidencias.
- Incidencias y resolución.
- Pagos manuales y liquidaciones.
- Notificaciones.
- Auditoría y reportes.

## Contratos de integración

Las integraciones entre eShokFix/eShokProveedor y eShokReparte deben usar APIs autenticadas, identificadores externos estables e idempotencia. Nunca confiar en el nombre del proveedor, rol, precio, estado de verificación o estado de pago enviados sin validación del servidor.

Los pedidos deben identificar organización, sucursal, artículo, cantidad, precio confirmado, origen, destino y solicitante. Los cambios de precio/disponibilidad requieren confirmación del proveedor antes de asignar entrega.

## GPS y privacidad

- Solicitar ubicación solo con una entrega activa y consentimiento/permisos del sistema.
- No rastrear continuamente a una persona fuera de su jornada o entrega.
- Limitar frecuencia y precisión a lo necesario.
- Proteger coordenadas en tránsito y almacenamiento.
- Definir expiración y acceso por rol.
- Registrar accesos administrativos a ubicaciones y evidencias.

## Fases

1. Contratos de dominio, estados, permisos y auditoría.
2. Backend y consola de operaciones: proveedores, repartidores y aprobaciones.
3. App Android de repartidor: registro, estados, disponibilidad y evidencia.
4. Asignación de pedidos y tracking.
5. Integración con eShokProveedor/eShokFixMobile.
6. Cobro manual en efectivo y conciliación.
7. Pruebas de seguridad, carga, conectividad intermitente y recuperación.

Los frameworks, mapas, infraestructura y proveedores externos se seleccionan en una decisión técnica separada antes de implementar dependencias.
