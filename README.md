# Base visual de INPROYECT

Clases de referencia para mantener el mismo diseño en las pantallas del equipo: azul marino, naranja, fondo claro y tarjetas blancas.

- `lib/design/brand.dart`: colores y espaciados.
- `lib/design/theme.dart`: tema de Flutter Material para botones, campos, títulos y tarjetas.
- `lib/design/components.dart`: tarjeta de sección, etiqueta de estado y nombre tipográfico.

Para usarlas, copiar estos archivos al módulo del proyecto e importar el tema:

```dart
import 'design/theme.dart';

MaterialApp(
  theme: InProjectTheme.light,
  home: MiPantalla(),
);
```

Los widgets de estos archivos usan `package:flutter/material.dart`. Las pantallas que usan `material_ui` necesitan adaptar sus componentes antes de aplicar este tema.

Esta rama contiene únicamente la base visual. Consultar o copiar estas clases; no fusionar la rama completa sobre la aplicación, ya que aquí no están los demás archivos del proyecto. El avance funcional del cliente está en `sergio/cliente`.