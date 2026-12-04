# Documentacion: Como Firestore almacena los datos en SaludYA

## Resumen

SaludYA usa Firebase Cloud Firestore como base de datos principal. Firestore no almacena la informacion como una base de datos SQL tradicional con tablas, filas y relaciones estrictas. Firestore es una base de datos NoSQL orientada a documentos.

En palabras simples: Firestore guarda los datos en documentos con estructura parecida a JSON.

Esto significa que cada registro de la app, como un usuario, un medico, una cita, un chat o una historia medica, se guarda como un documento con campos y valores.

## Firestore no es SQL

En una base de datos SQL, la informacion se organiza normalmente asi:

```text
Tabla: users

id | name | email | role
---|------|-------|------
1  | Ana  | ana@email.com | patient
2  | Juan | juan@email.com | doctor
```

En Firestore, la informacion se organiza asi:

```text
Coleccion: users

Documento: userId123
{
  "name": "Ana",
  "email": "ana@email.com",
  "role": "patient"
}
```

Firestore no trabaja con tablas SQL, sino con:

- Colecciones
- Documentos
- Campos
- Subcolecciones

## Firestore se parece a JSON

Los documentos de Firestore tienen una estructura muy parecida a JSON:

```json
{
  "name": "Dr. Juan",
  "specialty": "Medicina general",
  "location": "Consulta privada",
  "rating": 5,
  "nextSlot": "Disponible 9:00 AM",
  "isVerified": true
}
```

Aunque visualmente se parece a JSON, Firestore internamente maneja tipos de datos propios, como:

- string
- number
- boolean
- timestamp
- array
- map
- reference
- null

Por eso se puede decir que Firestore almacena la informacion como documentos tipo JSON, pero no como archivos `.json` simples.

## Estructura recomendada para SaludYA

Como SaludYA funciona como un marketplace de medicos particulares, la base de datos puede organizarse de esta forma:

```text
users
  userId
    name
    email
    role
    phone
    photoUrl
    createdAt

doctors
  doctorId
    name
    specialty
    location
    photoUrl
    rating
    nextSlot
    isVerified
    services

appointments
  appointmentId
    patientId
    doctorId
    dateTime
    status
    reason

conversations
  conversationId
    participantIds
    lastMessage
    updatedAt

conversations/{conversationId}/messages
  messageId
    senderId
    text
    sentAt
    readAt

medicalRecords
  recordId
    patientId
    doctorId
    diagnosis
    prescription
    notes
    attachments
    createdAt

patientMetrics
  metricId
    patientId
    type
    value
    unit
    recordedAt
```

## Ejemplo de coleccion users

La coleccion `users` debe guardar la informacion general de cada usuario registrado en Firebase Authentication.

Ejemplo:

```json
{
  "name": "Jose",
  "email": "jose@gmail.com",
  "role": "patient",
  "phone": "",
  "photoUrl": "",
  "createdAt": "2026-09-23T12:00:00Z"
}
```

El ID del documento normalmente debe ser el mismo UID que aparece en Firebase Authentication.

Ejemplo:

```text
Authentication UID:
S4mFtUkCj7YsrI75HjVvwabr3213

Firestore:
users/S4mFtUkCj7YsrI75HjVvwabr3213
```

Esto permite conectar el inicio de sesion con los datos del perfil dentro de Firestore.

## Ejemplo de coleccion doctors

La coleccion `doctors` guarda los perfiles publicos de los medicos particulares que se publican en SaludYA.

Ejemplo:

```json
{
  "name": "Dr. Juan",
  "specialty": "Medicina general",
  "location": "Consulta privada",
  "photoUrl": "https://example.com/doctor.jpg",
  "rating": 5,
  "nextSlot": "Disponible 9:00 AM",
  "isVerified": true
}
```

Esta coleccion funciona como el catalogo principal del marketplace.

Los pacientes pueden ver:

- Nombre del medico
- Especialidad
- Ubicacion
- Disponibilidad
- Foto
- Calificacion
- Estado de verificacion

## Ejemplo de chats paciente-doctor

Los chats entre paciente y medico deben guardarse en una coleccion principal llamada `conversations`. Cada documento representa una conversacion entre dos participantes: un paciente y un medico.

Dentro de cada conversacion se recomienda guardar una subcoleccion llamada `messages`, donde cada mensaje sea un documento independiente.

Esta estructura permite:

- Mostrar rapidamente la lista de conversaciones.
- Ordenar chats por ultimo mensaje.
- Cargar mensajes por partes, sin descargar todo el historial.
- Controlar que solo el paciente y el medico puedan acceder al chat.

Estructura recomendada:

```text
conversations/{conversationId}
  patientId
  doctorId
  participantIds
  appointmentId
  lastMessage
  lastMessageAt
  createdAt
  updatedAt
  status

conversations/{conversationId}/messages/{messageId}
  senderId
  receiverId
  text
  type
  sentAt
  readAt
```

Ejemplo de conversacion:

```json
{
  "patientId": "S4mFtUkCj7YsrI75HjVvwabr3213",
  "doctorId": "doctorJuanId",
  "participantIds": [
    "S4mFtUkCj7YsrI75HjVvwabr3213",
    "doctorJuanId"
  ],
  "appointmentId": "appointmentIdOpcional",
  "lastMessage": "Doctor, quiero agendar una consulta.",
  "lastMessageAt": "2026-09-23T13:30:00Z",
  "createdAt": "2026-09-23T13:20:00Z",
  "updatedAt": "2026-09-23T13:30:00Z",
  "status": "active"
}
```

Ejemplo de mensaje dentro de la conversacion:

```json
{
  "senderId": "S4mFtUkCj7YsrI75HjVvwabr3213",
  "receiverId": "doctorJuanId",
  "text": "Doctor, quiero agendar una consulta.",
  "type": "text",
  "sentAt": "2026-09-23T13:30:00Z",
  "readAt": null
}
```

El campo `lastMessage` sirve para que la app pueda mostrar una vista rapida de la conversacion sin tener que leer todos los mensajes. La subcoleccion `messages` guarda el historial completo.

No se recomienda guardar todos los mensajes en un solo campo o arreglo dentro de la conversacion, porque el documento puede crecer demasiado y ser dificil de consultar.

Para seguridad, las reglas de Firestore deberian permitir acceso solo si el UID del usuario autenticado esta dentro de `participantIds`.

## Ejemplo de historias medicas

Las historias medicas deben manejarse con mas cuidado porque son informacion sensible.

Ejemplo:

```json
{
  "patientId": "patientUserId",
  "doctorId": "doctorUserId",
  "diagnosis": "Dolor de garganta",
  "prescription": "Reposo e hidratacion",
  "notes": "Paciente estable",
  "attachments": [],
  "createdAt": "2026-09-23T13:00:00Z"
}
```

Esta informacion no debe ser publica. Solo deberian poder verla:

- El paciente dueño de la historia medica
- El medico autorizado
- Un administrador autorizado, si la app lo requiere

## Diferencia entre SQL y Firestore

| Concepto | SQL | Firestore |
|---|---|---|
| Estructura principal | Tablas | Colecciones |
| Registro | Fila | Documento |
| Campos | Columnas | Campos del documento |
| Relaciones | Llaves foraneas y joins | IDs, referencias o subcolecciones |
| Formato visual | Tabular | Similar a JSON |
| Escalabilidad | Relacional | NoSQL/documental |

## Ventajas de Firestore para SaludYA

Firestore encaja bien con SaludYA porque permite:

- Guardar perfiles de medicos particulares.
- Mostrar un catalogo de especialistas en tiempo real.
- Actualizar disponibilidad rapidamente.
- Manejar chats entre pacientes y medicos.
- Guardar metricas del paciente.
- Crear documentos flexibles para historias medicas.
- Sincronizar informacion entre app movil y Firebase.

## Punto importante de seguridad

Aunque Firestore sea flexible, la seguridad depende mucho de las reglas de Firestore.

Para SaludYA, las reglas deben evitar que:

- Un paciente vea historias medicas de otro paciente.
- Un medico no autorizado vea datos privados.
- Cualquier usuario pueda modificar perfiles de doctores.
- Usuarios normales cambien su rol a `admin` o `doctor`.

La informacion publica, como el perfil de un medico publicado, puede ser visible para los usuarios. La informacion privada, como historias medicas, chats y metricas, debe estar protegida.

## Conclusion

Firestore no guarda los datos en SQL. Los guarda en colecciones y documentos con una estructura parecida a JSON.

Para SaludYA, esto permite organizar la app como un marketplace medico, donde los doctores particulares tienen perfiles publicos y los pacientes pueden consultar informacion, agendar, chatear y manejar datos medicos privados con seguridad.
