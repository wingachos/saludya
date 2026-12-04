# SaludYa monorepo

Aplicación móvil/web en Flutter y API REST en Spring Boot con PostgreSQL, organizadas bajo `src`.

```text
src/
├── frontend/   # Flutter: Android, iOS, web y código Dart
└── backend/    # Spring Boot MVC + PostgreSQL + Docker/Railway
```

## Frontend

Lee [`src/frontend/README.md`](src/frontend/README.md). La app Flutter conserva Firebase Authentication y Firestore como implementación actual.

## Backend

Lee [`src/backend/README.md`](src/backend/README.md). La API MVC ofrece endpoints de doctores y citas y puede desplegarse desde `src/backend` en Railway.

## Base de datos local

Desde `src/backend`, ejecuta `docker compose up --build`. La API queda en `http://localhost:8080` y su estado en `/actuator/health`.

> El backend todavía no sustituye las operaciones Firebase de Flutter. Para usarlo desde la app, configura la URL de Railway y migra las operaciones al cliente HTTP. Usa exclusivamente datos ficticios en la demo.
