# Seguridad y responsabilidad operativa

## Alta de repartidores externos

Estados mínimos:
- `draft`: registro incompleto.
- `submitted`: solicitud enviada.
- `under_review`: revisión documental y de identidad.
- `needs_information`: requiere aclaraciones.
- `approved`: habilitado para operar.
- `rejected`: solicitud no aprobada.
- `suspended`: acceso temporalmente bloqueado.
- `revoked`: autorización retirada.

Solo `approved` puede habilitar disponibilidad y asignación de pedidos. Toda transición debe registrar actor, fecha, motivo y evidencia de auditoría.

## Verificación

La política debe combinar, según el riesgo y la legislación aplicable:
- comprobación de identidad y prueba de vida cuando sea legal y proporcional;
- verificación de teléfono y medios de contacto;
- revisión de documentación del vehículo cuando aplique;
- referencias y evidencia razonable de actividad de reparto;
- aceptación de contrato, código de conducta y reglas de manejo de mercancía;
- revisión humana para la aprobación inicial y para casos de riesgo.

No se debe almacenar más información de la necesaria. Los documentos sensibles deben cifrarse, restringirse por rol, registrar cada acceso y tener una política de eliminación. No exponer documentos completos a proveedores: estos reciben un estado de verificación y datos operativos mínimos.

## Repartidores internos

Cada repartidor interno está ligado a una organización proveedora. El proveedor administra altas, bajas, disponibilidad y asignaciones dentro de su ámbito. La plataforma conserva auditoría y puede bloquear cuentas por seguridad o abuso, con notificación y proceso de revisión.

## Entrega auditable

Cada entrega debe conservar:
- pedido y proveedor de origen;
- repartidor asignado y tipo de red (externo/interno);
- aceptación y cambios de asignación;
- marcas de tiempo de recogida y entrega;
- ubicación necesaria para la operación, con acceso limitado;
- evidencia de recogida/entrega cuando corresponda;
- incidencias, reportes, resolución y responsables;
- liquidación o pago asociado, si aplica.

## Incidencias y medidas

Un reporte no equivale automáticamente a una falta confirmada. Debe existir clasificación, evidencia, revisión, derecho de aclaración, decisión motivada y apelación. Los bloqueos preventivos pueden aplicarse ante riesgos urgentes, con revisión posterior documentada.

## Responsabilidad

eShokReparte debe operar un proceso verificable de incorporación, supervisión, atención de incidentes y trazabilidad. Las promesas contractuales, seguros, límites de responsabilidad y obligaciones legales deben definirse con asesoría jurídica en cada jurisdicción; una insignia de verificación no debe presentarse como garantía absoluta de conducta o de mercancía.
