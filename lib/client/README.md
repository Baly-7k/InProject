# Cliente

- `client_area.dart`: entrada del cliente desde `CustomDashboard`, navegación y carga de borradores por usuario.
- `client_projects.dart`: envío de solicitudes a revisión y consulta de proyectos del cliente.
- `project_draft_store.dart`: validación, persistencia local y estado de revisión.
- `project_draft_screens.dart`: lista, detalle y revisión del requerimiento.
- `project_request_form.dart`: asistente de rubro y especialidad, cobertura, descripción y condiciones.
- `demo_applications.dart`: postulaciones y selección con datos de ejemplo.
- `project_applications_page.dart`: lectura de propuestas recibidas.

La vista previa se ejecuta con `lib/main_client_preview.dart`. Los borradores se guardan en el dispositivo; las propuestas de ejemplo no se envían a Firebase. La selección de la demostración se reinicia al salir de ese recorrido.

## Colecciones de Firestore

Propuesta para integrar la publicación de requerimientos y la lectura de postulaciones entre cliente y proveedor.

| Ruta | Para qué se usa | Campos |
| --- | --- | --- |
| `users/{uid}` | Perfil existente de la cuenta | Se reutiliza el documento que usan el registro y el perfil. Los documentos nuevos guardan el UID de Firebase Auth como referencia. |
| `projects/{projectId}` | Solicitud del cliente | `clientId`, `title`, `category`, `specialties`, `coverageScope`, `description`, `department`, `district`, `province`, `publicLocation`, `serviceMode`, `providerTypeTarget`, `budgetCents` (entero en céntimos o `null`), `validityHours`, `status`, `createdAt`, `updatedAt`. El backend agrega `publishedAt` y `expiresAt` al publicar. |
| `projects/{projectId}/applications/{providerId}` | Postulación de un proveedor a un requerimiento | `providerId`, `message`, `quotedAmountCents` (entero en céntimos), `status`, `createdAt`, `updatedAt` y `providerSnapshot`. El ID coincide con el UID del proveedor. |
| `provider_profiles/{providerId}` | Ficha pública del proveedor | La ficha y sus permisos los define el módulo proveedor. |

Valores de `coverageScope`: `regional`, `departamental`, `nacional`. Falta acordar cómo se delimita el alcance regional para el filtro entre módulos. `serviceMode` admite `visita_tecnica` y `cotizacion_online`; `providerTypeTarget` admite `empresas` e `independientes`. `specialties` acepta hasta cinco opciones. Si incluye `Otros`, `otherSpecialty` contiene la descripción.

La ficha lee `displayName`, `specialties`, `department`, `province` y `district` de `providerSnapshot`. Para documentos anteriores, también admite `providerSummary`. Al aceptar o rechazar, guarda `status`, `reviewedAt` y `updatedAt` en la postulación.

`publicLocation` contiene solo la zona que el cliente decida compartir, como distrito y ciudad. La descripción también será visible para proveedores, por lo que el formulario de publicación debe advertir que no se incluyan direcciones exactas, teléfonos ni otros datos de contacto. Para los campos de fecha de Firestore se usan marcas de tiempo del servidor.

### Publicación y consultas

1. Revisar el borrador es un paso local. Al confirmar **Enviar a revisión**, la app escribe la solicitud como `pending_review` usando un ID estable. El formulario pide departamento, provincia y distrito. Si el reintento encuentra que la solicitud ya se guardó, la app confirma el documento del dueño sin sobrescribirlo. La vigencia de 24 horas comienza cuando moderación aprueba y publica.
2. **Mis proyectos** consulta `projects` con `clientId == uid` y muestra el estado que guarda Firestore.
3. El detalle de un requerimiento publicado lee su subcolección `applications`. El cliente puede abrir las propuestas recibidas y revisar la cotización y el mensaje.

### Permisos que debe validar la integración

- El cliente crea su solicitud como `pending_review` y consulta sus propios requerimientos. `clientId` es obligatorio e inmutable. La transición a `published` y el vencimiento corresponden a moderación y backend.
- El dueño del requerimiento puede leer sus postulaciones. Los permisos para recibir, publicar o cambiar el estado de otros documentos se coordinan con los módulos correspondientes.

La integración usa `inproject-3593e`. Incorporar los permisos de `projects.rules.fragment` al bloque vigente de `projects`, conservando los permisos autorizados de los demás módulos. Para probar el envío, crear un borrador desde una cuenta cliente, confirmar su revisión y comprobar que aparece como **Pendiente de revisión**.
