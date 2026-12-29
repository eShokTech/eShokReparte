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


## API de identidad (primera entrega funcional)

La API ya ofrece registro e inicio de sesión para repartidores externos:

- `POST /api/v1/auth/register`: crea la cuenta y un perfil externo en estado `draft`.
- `POST /api/v1/auth/login`: valida teléfono E.164 y contraseña.
- `GET /api/v1/auth/me`: devuelve la identidad de la sesión mediante Bearer token.
- `GET /api/v1/couriers/me`: consulta el perfil y su estado de verificación.
- `PATCH /api/v1/couriers/me/availability?available=true|false`: solo permite conectarse a perfiles aprobados.
- La app Android ya permite activar y desactivar la disponibilidad desde el panel; el control permanece bloqueado hasta que el perfil esté aprobado.
- El logotipo que se acaba de cargar se utiliza en la pantalla de acceso de la app Android.
- Contraseñas con hash Argon2 y tokens de acceso JWT de corta duración.
- Los registros externos comienzan sin disponibilidad y no pueden recibir pedidos hasta ser verificados y aprobados.

El registro todavía no equivale a aprobación: el proceso de revisión documental y aprobación humana se implementará como flujo separado. No se habilitan repartidores internos desde el registro público.

## Estado del desarrollo

- API FastAPI inicial en `backend/app`.
- PostgreSQL 19 como persistencia principal.
- Modelos iniciales multiempresa, perfiles de repartidor, verificaciones, pedidos, asignaciones, eventos, ubicación y auditoría.
- Migración inicial Alembic en `migrations/versions/0001_initial.py`.
- Aplicación Android Flutter en `apps/courier_mobile`.
- Quality gates de GitHub Actions para API y app Android.

## Stack y versiones

Consulta [Decisiones tecnológicas](docs/DECISIONES-TECNOLOGICAS.md). Base de referencia: Flutter 3.50.4 / Dart 3.14.4, Python 3.14.11, FastAPI 0.168.5 y PostgreSQL 19.

## Desarrollo local

1. Copia `.env.example` a `.env` y cambia todos los secretos.
2. Inicia los servicios: `docker compose up --build`.
3. La API queda disponible en `http://localhost:8000`.
4. Documentación OpenAPI: `http://localhost:8000/docs`.
5. Health check: `http://localhost:8000/api/v1/health/live`.

Para ejecutar las pruebas del backend:

```bash
python -m pip install .
python -m pip install pytest httpx ruff
ruff check backend tests migrations
pytest
```

Para la app Android (el endpoint se configura con `ESHOK_API_URL`; en emulador Android el valor predeterminado apunta a `10.0.2.2:8000`):

```bash
cd apps/courier_mobile
flutter create --platforms=android --org com.eshoktech --project-name eshok_reparte_courier .
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --debug
```

En un teléfono físico, pasa la IP o dominio del servidor, por ejemplo `--dart-define=ESHOK_API_URL=https://api.tudominio.com/api/v1`. No uses HTTP sin TLS en producción.

La primera migración de base de datos debe aplicarse con `alembic upgrade head` antes de habilitar endpoints que consulten las tablas. La aplicación todavía no está lista para producción: faltan el flujo completo de verificación documental y aprobación administrativa, autenticación y autorización multiempresa para proveedores, pedidos, asignación, tracking GPS, notificaciones y despliegue seguro.


## Entorno de demostración aislado

El modo demo es opt-in y requiere una base de datos PostgreSQL separada cuyo nombre de conexión incluya `/eshok_reparte_demo`. No debe apuntar a producción.

1. Crea una base de datos independiente llamada `eshok_reparte_demo`.
2. Configura `APP_ENV=demo`, `DEMO_MODE_ENABLED=true`, una `DATABASE_URL` que apunte a esa base y un `JWT_SECRET_KEY` exclusivo.
3. Aplica migraciones: `alembic upgrade head`.
4. Carga los datos ficticios: `python -m backend.scripts.seed_demo`.
5. Compila la app con `--dart-define=ESHOK_DEMO_MODE=true` y `--dart-define=ESHOK_API_URL=https://TU-SERVIDOR-DEMO/api/v1`.

Cuentas de demostración (solo para la base demo):
- Administrador: `+528990000001` / `DemoAdmin!2027`
- Repartidor: `+528990000002` / `DemoCourier!2027`

El seeder crea también un repartidor pendiente para probar revisión y una entrega ficticia para el repartidor aprobado. La app normal no muestra los accesos demo. El backend rechaza activar el modo demo fuera de `APP_ENV=demo` y exige el nombre de base independiente.
