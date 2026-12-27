# Decisiones técnicas iniciales

Fecha: 2026-12-27

## Versiones de referencia

- Flutter stable: 3.50.4
- Dart: 3.14.4
- Python: 3.14.11
- FastAPI: 0.168.5
- SQLAlchemy: 2.1.x
- PostgreSQL: 19
- Docker Compose: plugin v2

Las versiones exactas de dependencias Python se resolverán y fijarán en el lockfile de CI antes de desplegar. Las actualizaciones menores y de seguridad se automatizarán con revisión y pruebas.

## Decisiones

### Android: Flutter

Se elige Flutter porque eShokFix Mobile ya usa Flutter y el ecosistema requiere experiencia Android consistente. Se mantiene el foco Android; no se condiciona el producto a publicar en iOS. El SDK estable se fija por versión en CI para evitar que un cambio global rompa builds reproducibles.

### API: FastAPI

FastAPI ofrece API tipada, validación con Pydantic y OpenAPI automático, además de WebSockets para eventos de operación. El backend se mantiene independiente de las apps móviles.

### Persistencia: PostgreSQL

PostgreSQL es la fuente de verdad para organizaciones, perfiles, pedidos, asignaciones, eventos, incidencias y auditoría. Se adopta la versión mayor 19, recién publicada y soportada por el proyecto upstream. Para producción se fijará una versión menor concreta y se actualizará con el ciclo de parches.

### Datos y migraciones

SQLAlchemy 2.1 con API asíncrona y Alembic para migraciones versionadas. Se usa psycopg 3. Las operaciones críticas se ejecutan en transacciones; los endpoints de creación/confirmación aceptarán claves de idempotencia.

### Seguridad

- JWT de acceso corto y renovación rotativa con revocación.
- Contraseñas con Argon2id mediante pwdlib.
- Secretos solo por variables de entorno o gestor de secretos.
- Validación de organización y permisos en cada endpoint.
- Auditoría de cambios sensibles.
- No almacenar documentos de identidad o coordenadas más tiempo del necesario.
- CORS explícito; no usar comodines con credenciales.
- TLS obligatorio fuera de desarrollo local.

### Infraestructura

Docker para API y PostgreSQL. Redis no se incorpora todavía: se añadirá cuando existan necesidades reales de colas, presencia o rate limiting distribuido, evitando introducir una dependencia antes de necesitarla. Las tareas durables críticas deben persistirse en PostgreSQL incluso cuando se añada Redis.

## Estructura del repositorio

- `backend/`: API FastAPI.
- `migrations/`: migraciones Alembic.
- `tests/`: pruebas automatizadas.
- `apps/courier_mobile/`: app Android Flutter.
- `docs/`: contratos de dominio, seguridad e integración.

## Condición para producción

La base actual es un esqueleto de desarrollo. Antes de producción faltan autenticación completa, autorización multiempresa, modelos y migraciones de negocio, límites de tasa, observabilidad, copias de seguridad, gestión de secretos, CI/CD y pruebas de seguridad.
