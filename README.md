# INPROYECT - módulo de cliente

El avance de Sergio está consolidado en **`sergio/cliente`**. La aplicación activa
se encuentra en la raíz del repositorio. La carpeta `app/` es una copia anterior
y no debe utilizarse para continuar este módulo.

Abrir `InProject-Cliente.code-workspace` en VS Code y elegir
**InProject · Cliente (vista previa)**, o ejecutar desde la raíz:

```sh
flutter pub get
flutter run -t lib/main_client_preview.dart
```

Incluye inicio y categorías, borradores locales con revisión antes de publicar y
una demostración de postulaciones, ficha profesional y selección de propuestas.
La demostración no contrata, cobra ni escribe en Firebase. La configuración
Firebase del equipo sigue pendiente de confirmación para los recorridos reales.

- [Organización y estado del módulo](lib/client/README.md)
- [Capturas del avance del 24 de noviembre](docs/avances/2026-11-24/README.md)
- Pruebas: `flutter test --no-pub test/client_drafts_test.dart test/widget_test.dart test/client_applications_test.dart`
- Análisis: `flutter analyze --no-pub lib test`

Las ramas de desarrollo anteriores de Sergio fueron reemplazadas por esta rama.
Las ramas de los demás integrantes no forman parte de esta consolidación.

## Referencias de Flutter

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
