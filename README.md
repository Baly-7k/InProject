# INPROYECT

Aplicación Flutter para conectar clientes con profesionales técnicos.

La aplicación activa está en la raíz. `app/` conserva una versión anterior.

## Ejecutar

```sh
flutter pub get
flutter run -t lib/main.dart
```

Para probar el módulo de cliente sin Firebase:

```sh
flutter run -t lib/main_client_preview.dart
```

## Comprobaciones

```sh
flutter analyze --no-pub lib test
flutter test --no-pub test/client_drafts_test.dart test/widget_test.dart test/client_applications_test.dart
```

La vista previa guarda borradores localmente y usa propuestas de ejemplo. No realiza contrataciones ni pagos. La conexión Firebase de esos recorridos sigue pendiente.
