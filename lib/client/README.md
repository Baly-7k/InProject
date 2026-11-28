# Módulo de cliente

## Primer recorrido - 28 de noviembre de 2026

Base: `origin/main` en `d5e1458`. Rama consolidada: `sergio/cliente`.
Esta versión sigue la misma estructura de la raíz que utiliza la rama del proveedor.
Las capturas y el resumen del 24 de noviembre se conservan en `docs/avances/2026-11-24/`.

El cliente es quien busca contratar servicios. El recorrido implementado es:

Inicio → Proyectos → Crear proyecto → Guardar borrador → Detalle → Editar borrador.

El inicio y sus categorías reutilizan el diseño anterior, basado en el tablero de
cliente compartido. La creación del borrador es el paso preparatorio del proyecto;
todavía no completa el flujo de postulaciones, contratación, pagos y mediación.

## Qué funciona

- Lista de borradores y estado vacío.
- Formulario con título, rubro, descripción, ubicación y presupuesto opcional en soles.
- Validación de datos antes de guardar.
- Consulta y edición sin duplicar el borrador.
- Persistencia en el dispositivo, separada por identificador de usuario.
- Mensaje de error y reintento si no se pueden leer los borradores.
- Vista previa separada, sin iniciar Firebase ni simular una cuenta autenticada.

Los datos locales no se envían a Firestore, no son visibles para proveedores y no
se comparten entre dispositivos. Borrar los datos de la aplicación o desinstalarla
puede eliminar estos borradores. Los proyectos aún no se publican.

## Cómo probar

Abrir `InProject-Cliente.code-workspace`. Ejecutar desde la raíz:

```sh
flutter pub get
flutter run -t lib/main_client_preview.dart
```

En VS Code, seleccionar **InProject · Cliente (vista previa)** y pulsar F5.
El panel autenticado también integra el módulo para el rol `cliente`; no se ha
verificado en este avance el registro o login reales.

## Coordinación con el equipo

- Login, registro, perfil y módulo de proveedor permanecen sin cambios.
- La integración al panel compartido se limita a importar `ClientArea` y mostrarla
  cuando el rol activo es `cliente`. Al integrar la rama del proveedor se deberán
  conservar las dos condiciones de enrutamiento.
- `main` cambió el paquete Android a `com.inproyect.app`.
- Su `firebase_options.dart` apunta a `inproject-3593e` en Android y a
  `inproject-68574` en otras plataformas, distintos de `inproyect-24922`.
  Falta confirmar con el responsable el proyecto definitivo; no se cambiaron sus credenciales.
- La restricción de Dart permite la versión 3.13.7 instalada en esta laptop.
- No versionar archivos generados, cachés de Gradle ni rutas particulares de cada equipo.

## Validación

`flutter test --no-pub test/client_drafts_test.dart test/widget_test.dart`
cubre persistencia y edición, separación entre cuentas, validación de entradas,
datos locales dañados y el recorrido móvil completo de creación y edición.

## Segundo paso: revisión antes de publicar (cambios locales)

Desde el detalle del borrador se puede abrir **Revisar para publicar**, comprobar
los datos y confirmar que se revisaron. La confirmación cambia el estado local a
**Listo para publicar**. Volver sin confirmar conserva el borrador.

Este estado todavía no es una publicación real: no envía solicitudes a proveedores
ni escribe en Firestore. Los proyectos revisados se conservan al reabrir la aplicación.
Si se edita un proyecto revisado, vuelve a borrador y requiere una nueva revisión.
Si sus datos cambian mientras está abierta la revisión, se impide confirmar una versión antigua.
Los borradores de la primera entrega siguen siendo compatibles.

Validación de esta entrega: nueve pruebas aprobadas y análisis de `lib` y `test`
sin problemas. Este paso se desarrolló inicialmente sin commit ni push y después se
incluyó en la consolidación de `sergio/cliente`, solicitada por el usuario.

Próximo avance: acordar proyecto Firebase, colección y reglas para habilitar la
publicación real y recibir postulaciones, conservando el borrador durante los errores.

## Tercer paso: postulaciones, ficha y selección (demostración local)

En la vista previa del cliente, abrir **Proyectos → Probar postulaciones (demo)**.
El recorrido usa el proyecto de ejemplo «Techo metálico y rejas de cochera» y los
tres candidatos del tablero compartido: Roberto Vargas, Marcos Quispe y Juan Carlos Ramos.

- Comparar postulantes y sus montos de ejemplo.
- Abrir la ficha con especialidad, tarifas, cuadrilla y referencias ilustrativas.
- Revisar el resumen de la propuesta y marcar la confirmación antes de seleccionar.
- Volver a la lista y ver cuál propuesta quedó seleccionada.
- Cambiar de selección, descartar una propuesta con confirmación y recuperarla con Deshacer.

Las fichas, precios, reseñas y selecciones son demostrativos. No se presentan como
profesionales verificados ni propuestas reales. La cuadrilla se muestra aparte de
la propuesta y no se incluye automáticamente en el monto.

La demostración no utiliza los proyectos guardados del usuario, no escribe en Firebase,
no notifica a nadie y no contrata ni cobra. Su selección dura mientras la demostración
esté abierta y se reinicia al salir y volver a abrirla. El acceso está habilitado solo
en `main_client_preview.dart`; no aparece en el panel autenticado.

Validación: catorce pruebas aprobadas y análisis sin problemas. Se verificaron además
la confirmación obligatoria, selección única, descarte y recuperación, y separación
de la demostración respecto al panel real. Este paso también se incluye en la rama
consolidada `sergio/cliente` por solicitud del usuario.
