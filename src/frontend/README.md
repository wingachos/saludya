# Flutter frontend

Ejecuta `flutter pub get` y luego `flutter run` desde esta carpeta.

Firebase Authentication conserva las sesiones. Firestore sigue manejando perfiles, médicos, chats y citas que ya existían. Las reservas nuevas se envían a la API Spring Boot, y la app combina citas nuevas e históricas en las pantallas de paciente y médico.

Al compilar para una API pública en Railway, pasa la URL con `--dart-define`:

```bash
flutter build apk --dart-define=API_BASE_URL=https://TU-DOMINIO.up.railway.app
```

El token de Firebase se envía como bearer token; no se incrustan credenciales de PostgreSQL en la app. Revisa [../backend/README.md](../backend/README.md) para seguridad y endpoints.
