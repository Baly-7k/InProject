# Módulo de cliente

## Primer recorrido - 28 de noviembre de 2026

Base: `origin/main` en `d5e1458`. Rama: `desarrollo/modulo-cliente`.
Esta versión sigue la misma estructura de la raíz que utiliza la rama del proveedor.
La rama anterior `desarrollo/panel-mockups` conserva el avance y evidencias de noviembre 24.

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

Próximo avance: acordar proyecto Firebase, colección y reglas para publicar
requerimientos y recibir postulaciones, conservando el borrador durante los errores.
