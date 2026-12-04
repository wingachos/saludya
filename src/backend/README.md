# Telemedi API (Spring Boot + MVC + PostgreSQL)

API REST MVC para la app SaludYA. El código está separado en `controller`, `service`, `repository`, `model` y `exception`.

## Ejecutar localmente

Requisitos: Docker Desktop y Java 21 (Docker usa Maven dentro del build).

```bash
docker compose up --build
```

La API queda en `http://localhost:8080`; salud en `/actuator/health`.

## Endpoints

- `GET/POST /api/doctors`, `GET/PUT/DELETE /api/doctors/{id}`
- `GET/POST /api/appointments`, `GET/DELETE /api/appointments/{id}`
- `GET /api/appointments/patient/{patientId}` y `/doctor/{doctorId}`
- `PATCH /api/appointments/{id}/status` con `{ "status": "Confirmada" }`

Al crear cita, envía `doctorId` y el objeto `appointment` con `patientId`, `patientName`, `appointmentDate` (YYYY-MM-DD), `time`, `reason` y `mode`.

## Railway

Despliega el directorio `backend` como servicio Docker. Añade PostgreSQL al mismo proyecto Railway y configura estas variables del servicio API con referencias al servicio Postgres:

- `SPRING_DATASOURCE_URL=jdbc:postgresql://${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/${{Postgres.PGDATABASE}}`
- `SPRING_DATASOURCE_USERNAME=${{Postgres.PGUSER}}`
- `SPRING_DATASOURCE_PASSWORD=${{Postgres.PGPASSWORD}}`
- `JPA_DDL_AUTO=update`

Railway asigna `PORT` automáticamente. El health check está configurado en `/actuator/health`.

> La API aún no reemplaza las llamadas Firebase de Flutter; hace falta configurar la URL pública y migrar las operaciones elegidas del cliente a HTTP. No cargues datos reales de salud en el prototipo.
