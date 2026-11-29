# Diseño compartido

Ejecutar `flutter run -t lib/main_design.dart` o seleccionar **InProject · Catálogo de diseño** en VS Code.

El catálogo reúne referencias de acceso, cliente, proveedor y administración. Los formularios de referencia usan datos de ejemplo y sus botones no escriben en Firebase ni realizan pagos. La vista de cliente conserva los borradores locales de demostración.

Para adoptar el diseño:

- Usar `InProjectColors` de `brand.dart` para colores.
- Aplicar `InProjectTheme.light` en aplicaciones con Material de Flutter.
- Usar `InProjectLegacyTheme.light` donde todavía se importa `material_ui`.
- Reutilizar `InProjectSection`, `InProjectStatus` e `InProjectWordmark` de `components.dart`.

Azul marino `#12305B`, naranja `#FFA500`, fondo `#F7F9FC`. Texto principal de 16 px, títulos de 22–26 px, margen de página de 24 px y controles de al menos 48 px de alto. Sobre naranja se usa texto azul marino.

Las referencias definen la apariencia; las acciones, permisos y persistencia se conectan en cada módulo. El nombre tipográfico del catálogo no sustituye el archivo del logo oficial.
