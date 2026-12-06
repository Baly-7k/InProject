# Cliente

- `client_area.dart`: navegación y carga de borradores por usuario.
- `project_draft_store.dart`: validación, persistencia local y estado de revisión.
- `project_draft_screens.dart`: lista, formulario, detalle y revisión del requerimiento.
- `demo_applications.dart`: postulaciones y selección con datos de ejemplo.
- `dashboard.dart`: entrada al panel desde la sesión autenticada.

La vista previa se ejecuta con `lib/main_client_preview.dart`. Los borradores se guardan en el dispositivo; las propuestas de ejemplo no se envían a Firebase. La selección de la demostración se reinicia al salir de ese recorrido.

## Colecciones de Firestore

Propuesta para integrar la publicación de requerimientos y la lectura de postulaciones entre cliente y proveedor.

| Ruta | Para qué se usa | Campos |
| --- | --- | --- |
| `users/{uid}` | Perfil existente de la cuenta | Se reutiliza el documento que usan el registro y el perfil. Los documentos nuevos guardan el UID de Firebase Auth como referencia. |
| `projects/{projectId}` | Requerimiento publicado por el cliente | `clientId`, `title`, `category`, `description`, `publicLocation`, `budgetCents` (entero o `null`, en soles), `status`, `createdAt`, `updatedAt`. |
| `projects/{projectId}/applications/{providerId}` | Postulación de un proveedor a un requerimiento | `providerId`, `message`, `quotedAmountCents` (entero en soles), `status`, `createdAt`, `updatedAt`. El ID del documento coincide con el UID del proveedor para limitarlo a una postulación por requerimiento. |

`publicLocation` contiene solo la zona que el cliente decida compartir, como distrito y ciudad. La descripción también será visible para proveedores, por lo que el formulario de publicación debe advertir que no se incluyan direcciones exactas, teléfonos ni otros datos de contacto. Para los campos de fecha de Firestore se usan marcas de tiempo del servidor.

### Publicación y consultas

1. Revisar y marcar un borrador como **Listo para publicar** sigue siendo un paso local. Al confirmar **Publicar** con sesión iniciada, se crea `projects/{projectId}` con `clientId` igual al UID de la sesión y `status: published`. El ID se deriva del UID y del ID local del borrador. La transacción conserva el documento si ya existe y el borrador se retira de la lista local después de confirmar la escritura.
2. **Mis proyectos** consulta `projects` con `clientId == uid`. El listado de oportunidades del proveedor consulta por `status == published`. Si dichos listados se ordenan por `createdAt` en Firestore, se necesitan índices compuestos para cada filtro con ese orden.
3. El detalle del requerimiento lee su subcolección `applications`. Cada postulación comienza como `submitted`. El cambio a `accepted` o `rejected` depende de la decisión del cliente propietario. Si se habilita la selección de un solo proveedor, el cierre del requerimiento y la aceptación de su postulación deben guardarse en una misma transacción.

### Permisos que debe validar la integración

- El cliente crea y consulta sus requerimientos. `clientId` es obligatorio e inmutable. El cliente crea el requerimiento en estado `published` y puede cerrarlo mediante la transición `published → closed`.
- Los proveedores habilitados solo consultan requerimientos publicados y solo crean su propia postulación para un requerimiento abierto. El documento y `providerId` deben coincidir con el UID de la sesión. El proveedor puede leer su propia postulación. Los permisos de proveedor deben provenir de una fuente que el usuario no pueda modificar, como declaraciones de autenticación asignadas por el servidor.
- El dueño del requerimiento ve sus postulaciones y puede cambiar su estado. Los permisos de lectura de perfiles públicos se definen con el módulo proveedor. El recorrido de postulaciones no requiere abrir el acceso a los datos privados de `users`.

La primera integración permite **publicar un borrador autenticado y mostrarlo en Mis proyectos** cuando la app usa `inproject-3593e`. `projects.rules.fragment` contiene las reglas de creación y lectura del propietario para incorporar a las reglas vigentes de ese proyecto. La consulta actual filtra por `clientId` y ordena los resultados en la app. La escritura de postulaciones reales se coordina con el módulo proveedor.
