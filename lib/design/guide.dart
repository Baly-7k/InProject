import 'package:flutter/material.dart';

import 'brand.dart';
import 'components.dart';

class DesignGuide extends StatelessWidget {
  const DesignGuide({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Guía visual')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const InProjectWordmark(),
            const SizedBox(height: 8),
            const Text('Referencia común para las pantallas del equipo.'),
            const SizedBox(height: 24),
            const InProjectSection(
              title: 'Colores',
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _Swatch('Azul marino', '#12305B', InProjectColors.navy),
                  _Swatch('Naranja', '#FFA500', InProjectColors.orange),
                  _Swatch('Fondo', '#F7F9FC', InProjectColors.background),
                ],
              ),
            ),
            InProjectSection(
              title: 'Tipografía y espacio',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Título de pantalla',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Texto de contenido claro y fácil de leer.',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Fuente: Roboto · Títulos: 22–26 · Texto: 16\nMárgenes: 24 · Separaciones: 8 y 16\nBordes redondeados: 12–16',
                  ),
                ],
              ),
            ),
            InProjectSection(
              title: 'Botones y campos',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: 'Rejas para cochera',
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del proyecto',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Acción principal'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('Acción secundaria'),
                  ),
                ],
              ),
            ),
            const InProjectSection(
              title: 'Ejemplo de tarjeta',
              subtitle: 'Soldadura y estructuras · Arequipa',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rejas para cochera',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8),
                  Text('Información breve del servicio o proyecto.'),
                  SizedBox(height: 16),
                  InProjectStatus(label: 'En revisión'),
                ],
              ),
            ),
            const Text(
              'Usar azul en encabezados y acciones principales; naranja en detalles de marca. Mantener fondo claro, tarjetas blancas e iconos del mismo estilo.',
              style: TextStyle(color: InProjectColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.hex, this.color);
  final String label;
  final String hex;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 145,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: InProjectColors.border),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(hex, style: const TextStyle(color: InProjectColors.muted)),
      ],
    ),
  );
}
