# Cliente

- `client_area.dart`: navegación y carga de borradores por usuario.
- `project_draft_store.dart`: validación, persistencia local y estado de revisión.
- `project_draft_screens.dart`: lista, formulario, detalle y revisión del requerimiento.
- `demo_applications.dart`: postulaciones y selección con datos de ejemplo.
- `dashboard.dart`: entrada al panel desde la sesión autenticada.

La vista previa se ejecuta con `lib/main_client_preview.dart`. Los borradores se guardan en el dispositivo; las propuestas de ejemplo no se envían a Firebase. La selección de la demostración se reinicia al salir de ese recorrido.
