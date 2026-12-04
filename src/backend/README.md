# Backend SaludYa

API REST con arquitectura MVC: controladores, servicios, repositorios, entidades y manejo de excepciones. Usa Spring Boot 3, Spring Data JPA y PostgreSQL.

## Seguridad

La API valida los Firebase ID tokens (`iss`, audiencia, firma y expiración) usando el proyecto `telemedi-app`. Envía el token como `Authorization: Bearer <Firebase ID token>`. `/actuator/health` es público para el health check; `/api/**` requiere autenticación.

Las consultas de citas solo devuelven registros del paciente o médico autenticado. El paciente solo puede cancelar y el médico puede actualizar el estado según las transiciones permitidas. Las escrituras del directorio REST de médicos requieren el custom claim firmado `role=admin`; la aplicación Flutter actualmente administra sus médicos en Firestore.

## Endpoints

- `GET /api/doctors` y `GET /api/doctors/{id}`: directorio de médicos autenticado.
- `POST /api/appointments`: crear una cita en PostgreSQL.
- `GET /api/appointments/{id}`: leer una cita como paciente o médico participante.
- `GET /api/appointments/patient/{patientId}` y `/api/appointments/doctor/{doctorId}`: listar citas propias.
- `PATCH /api/appointments/{id}/status` con `{ "status": "Confirmada" }`.
- `DELETE /api/appointments/{id}`: eliminar solo si el usuario es participante.

Para crear una cita, envía `doctorId`, `doctorName`, `specialty`, `rating`, `nextSlot`, `photoUrl`, `location`, `verified`, `appointmentDate` (`YYYY-MM-DD`), `time`, `reason` y `mode`. El identificador, correo y nombre del paciente se obtienen del token de Firebase.

## Ejecutar localmente

Requisitos: Docker Desktop. En esta carpeta:

```bash
docker compose up --build
```

La API queda en `http://localhost:8080`; salud en `/actuator/health`. Para una app móvil local se puede compilar con `--dart-define=API_BASE_URL=http://10.0.2.2:8080` en el emulador Android y `http://localhost:8080` en Web de escritorio.

## Railway

Railway despliega esta carpeta (`src/backend`) como un servicio Docker y vincula un servicio PostgreSQL. Variables del servicio API:

- `SPRING_DATASOURCE_URL=jdbc:postgresql://${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/${{Postgres.PGDATABASE}}`
- `SPRING_DATASOURCE_USERNAME=${{Postgres.PGUSER}}`
- `SPRING_DATASOURCE_PASSWORD=${{Postgres.PGPASSWORD}}`
- `FIREBASE_PROJECT_ID=telemedi-app`
- `JPA_DDL_AUTO=update`

Railway asigna `PORT` y el health check usa `/actuator/health`. El dominio público actual de la API es `https://saludya-production-7e14f455.up.railway.app`; Flutter ya lo usa por defecto. Se puede sobrescribir para otros entornos con `--dart-define=API_BASE_URL=https://<dominio>`.

Las citas históricas no se migran: permanecen en Firestore. La app las combina con los registros nuevos de PostgreSQL y conserva el origen al actualizar su estado.
