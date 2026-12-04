# SaludYa

Aplicación Flutter con backend REST MVC en Spring Boot y PostgreSQL.

```text
src/
├── frontend/   # Flutter, Android, iOS, Web, Firebase Auth y Firestore
└── backend/    # Spring Boot MVC, JPA y PostgreSQL
```

## Datos

- Firebase Auth valida el inicio de sesión. La API valida cada Firebase ID token antes de permitir acceso a `/api/**`.
- Las citas nuevas se guardan en PostgreSQL.
- Las citas históricas siguen en Firestore y se muestran junto con las citas de PostgreSQL. No se copian ni eliminan datos históricos.
- Usuarios, perfiles, directorio de médicos y chat continúan usando Firebase.

## Despliegue

Railway despliega el servicio API desde `src/backend`; el servicio PostgreSQL debe estar vinculado a esa API. Configura `FIREBASE_PROJECT_ID=telemedi-app` en Railway.

Para compilar Android una vez que la API tenga un dominio público:

```bash
cd src/frontend
flutter pub get
flutter build apk --dart-define=API_BASE_URL=https://TU-DOMINIO.up.railway.app
```

Más detalles en [src/backend/README.md](src/backend/README.md) y [src/frontend/README.md](src/frontend/README.md).
