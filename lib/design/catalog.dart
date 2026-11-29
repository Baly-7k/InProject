import 'package:flutter/material.dart';

import '../main_client_preview.dart';
import '../client/demo_applications.dart';
import 'brand.dart';
import 'components.dart';

class DesignCatalog extends StatelessWidget {
  const DesignCatalog({super.key});
  static const groups = <String, List<String>>{
    'Acceso y cuenta': [
      'Bienvenida',
      'Inicio de sesión',
      'Verificación SMS',
      'Registro de datos',
      'Elección de rol',
      'Identidad y documentos',
      'Perfil del usuario',
    ],
    'Cliente': [
      'Inicio del cliente',
      'Nuevo requerimiento',
      'Mis proyectos',
      'Revisión del requerimiento',
      'Postulaciones',
      'Ficha y selección',
      'Seguimiento del trabajo',
      'Calificación',
      'Billetera y recarga',
      'Ayuda y asesor',
    ],
    'Proveedor': [
      'Acreditación del proveedor',
      'Panel del proveedor',
      'Tarifas y portafolio',
      'Oportunidades',
      'Nueva propuesta',
      'Cobros del proveedor',
    ],
    'Administración y moderación': [
      'Panel de administración',
      'Validación de publicaciones',
      'Reportes y sanciones',
      'Mediación y resolución',
    ],
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Diseño de INPROYECT')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const InProjectWordmark(),
            const SizedBox(height: 8),
            const Text(
              'Pantallas y componentes compartidos',
              style: TextStyle(color: InProjectColors.muted),
            ),
            const SizedBox(height: 24),
            InProjectSection(
              title: 'Sistema visual',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      InProjectStatus(label: 'Azul marino'),
                      InProjectStatus(
                        label: 'Naranja',
                        color: Color(0xFFA66100),
                      ),
                      InProjectStatus(
                        label: 'Confirmado',
                        color: InProjectColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: 'Dato de ejemplo',
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Campo de formulario',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: () => designAction(context),
                        child: const Text('Acción principal'),
                      ),
                      OutlinedButton(
                        onPressed: () => designAction(context),
                        child: const Text('Acción secundaria'),
                      ),
                      const FilledButton(
                        onPressed: null,
                        child: Text('No disponible'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            for (final group in groups.entries) ...[
              const SizedBox(height: 12),
              Text(group.key, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final screen in group.value)
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    title: Text(screen),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _screen(context, screen),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _screen(BuildContext catalogContext, String title) {
    if (title == 'Inicio del cliente') {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Vista previa del cliente'),
          leading: BackButton(
            onPressed: () => Navigator.of(catalogContext).pop(),
          ),
        ),
        body: const ClientPreview(),
      );
    }
    if (title == 'Postulaciones' || title == 'Ficha y selección') {
      return const DemoApplicationsPage();
    }
    return _ReferenceScreen(title: title);
  }
}

class _ReferenceScreen extends StatelessWidget {
  const _ReferenceScreen({required this.title});
  final String title;

  Widget field(String label, [String? value]) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: value,
      readOnly: true,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Widget action(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: FilledButton(
      onPressed: () => designAction(context),
      child: Text(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final widgets = <Widget>[];
    switch (title) {
      case 'Bienvenida':
        widgets.addAll([
          const SizedBox(height: 40),
          const InProjectWordmark(size: 44),
          const SizedBox(height: 12),
          Text(
            'Conectando oportunidades.',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 24),
          const Text(
            'Encuentra profesionales técnicos y organiza tus proyectos en un solo lugar.',
          ),
          const SizedBox(height: 32),
          action(context, 'Comenzar ahora'),
          OutlinedButton(
            onPressed: () => designAction(context),
            child: const Text('Ya tengo cuenta'),
          ),
        ]);
      case 'Inicio de sesión':
        widgets.addAll([
          Text(
            'Te damos la bienvenida',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text('Ingresa para continuar con tus proyectos.'),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => designAction(context),
            icon: const Icon(Icons.account_circle_outlined),
            label: const Text('Continuar con Google'),
          ),
          const SizedBox(height: 24),
          field('Número de teléfono', '+51 987 654 321'),
          action(context, 'Enviar código'),
          TextButton(
            onPressed: () => designAction(context),
            child: const Text('Recuperar acceso'),
          ),
        ]);
      case 'Verificación SMS':
        widgets.addAll([
          Text(
            'Verifica tu número',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text('Ingresa el código que recibiste en tu teléfono.'),
          const SizedBox(height: 24),
          field('Código de verificación', '8 3 9 2 0 1'),
          action(context, 'Verificar y continuar'),
          TextButton(
            onPressed: () => designAction(context),
            child: const Text('Volver a enviar código'),
          ),
        ]);
      case 'Registro de datos':
      case 'Perfil del usuario':
        widgets.addAll([
          const InProjectSection(
            title: 'Información personal',
            child: Text('Completa tus datos para continuar.'),
          ),
          field('Nombre', 'Carlos'),
          field('Apellidos', 'Mendoza'),
          field('Correo electrónico', 'usuario@ejemplo.com'),
          field('Teléfono', '+51 987 654 321'),
          field('Ubicación', 'Arequipa'),
          action(
            context,
            title == 'Perfil del usuario' ? 'Guardar cambios' : 'Continuar',
          ),
        ]);
      case 'Elección de rol':
        widgets.addAll([
          Text(
            '¿Cómo usarás InProject?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          const InProjectSection(
            title: 'Cliente',
            subtitle: 'Busco contratar un servicio técnico.',
            child: Icon(
              Icons.person_outline,
              size: 42,
              color: InProjectColors.navy,
            ),
          ),
          const InProjectSection(
            title: 'Proveedor',
            subtitle: 'Ofrezco mis servicios y experiencia.',
            child: Icon(
              Icons.engineering_outlined,
              size: 42,
              color: InProjectColors.navy,
            ),
          ),
          action(context, 'Continuar'),
        ]);
      case 'Identidad y documentos':
      case 'Acreditación del proveedor':
        widgets.addAll([
          const InProjectStatus(label: 'Verificación pendiente'),
          const SizedBox(height: 20),
          field('Documento de identidad'),
          if (title == 'Acreditación del proveedor') ...[
            field('Categoría de servicio', 'Soldadura y estructuras'),
            field('Oficio principal', 'Soldador'),
            field('Cobertura', 'Arequipa'),
          ],
          for (final label in [
            'Frente del documento',
            'Reverso del documento',
            'Fotografía personal',
          ])
            InProjectSection(
              title: label,
              child: OutlinedButton.icon(
                onPressed: () => designAction(context),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Agregar imagen'),
              ),
            ),
          action(context, 'Enviar para revisión'),
        ]);
      case 'Nuevo requerimiento':
      case 'Nueva propuesta':
        widgets.addAll([
          Text(
            title == 'Nuevo requerimiento'
                ? 'Cuéntanos qué necesitas'
                : 'Presenta tu propuesta',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          field('Título', 'Rejas para cochera'),
          field('Rubro', 'Soldadura y estructuras'),
          field('Descripción', 'Trabajo y características del servicio'),
          field('Ubicación', 'Paucarpata, Arequipa'),
          field('Presupuesto referencial', 'S/ 480.00'),
          action(
            context,
            title == 'Nuevo requerimiento'
                ? 'Guardar borrador'
                : 'Revisar propuesta',
          ),
        ]);
      case 'Mis proyectos':
      case 'Oportunidades':
        widgets.addAll([
          const InProjectStatus(label: 'Solicitudes abiertas'),
          const SizedBox(height: 20),
          for (final name in [
            'Rejas para cochera',
            'Pintura de departamento',
            'Instalación de luminarias',
          ])
            InProjectSection(
              title: name,
              subtitle: 'Arequipa · Datos de ejemplo',
              child: Row(
                children: [
                  const Expanded(child: Text('Ver información del proyecto')),
                  IconButton(
                    onPressed: () => designAction(context),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ],
              ),
            ),
          action(
            context,
            title == 'Mis proyectos' ? 'Crear proyecto' : 'Explorar rubros',
          ),
        ]);
      case 'Revisión del requerimiento':
      case 'Seguimiento del trabajo':
        widgets.addAll([
          InProjectStatus(
            label: title == 'Seguimiento del trabajo'
                ? 'En ejecución'
                : 'Borrador local',
          ),
          const SizedBox(height: 20),
          const InProjectSection(
            title: 'Rejas para cochera',
            subtitle: 'Soldadura y estructuras',
            child: Text(
              'Ubicación: Paucarpata, Arequipa\nPresupuesto referencial: S/ 480.00\nDescripción: instalación de rejas metálicas.',
            ),
          ),
          if (title == 'Seguimiento del trabajo')
            const InProjectSection(
              title: 'Avance del servicio',
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('Propuesta aceptada'),
                  ),
                  ListTile(
                    leading: Icon(Icons.construction),
                    title: Text('Trabajo en ejecución'),
                  ),
                  ListTile(
                    leading: Icon(Icons.flag_outlined),
                    title: Text('Entrega pendiente'),
                  ),
                ],
              ),
            ),
          action(
            context,
            title == 'Seguimiento del trabajo'
                ? 'Revisar entrega'
                : 'Confirmar revisión',
          ),
          OutlinedButton(
            onPressed: () => designAction(context),
            child: Text(
              title == 'Seguimiento del trabajo'
                  ? 'Solicitar ayuda'
                  : 'Editar datos',
            ),
          ),
        ]);
      case 'Calificación':
        widgets.addAll([
          Text(
            '¿Cómo fue el servicio?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 12,
            children: [
              Icon(Icons.star, color: Color(0xFFA66100), size: 36),
              Icon(Icons.star, color: Color(0xFFA66100), size: 36),
              Icon(Icons.star, color: Color(0xFFA66100), size: 36),
              Icon(Icons.star, color: Color(0xFFA66100), size: 36),
              Icon(Icons.star_border, color: Color(0xFFA66100), size: 36),
            ],
          ),
          const SizedBox(height: 24),
          field('Tu opinión', 'Comparte tu experiencia con el servicio.'),
          action(context, 'Enviar calificación'),
        ]);
      case 'Panel del proveedor':
      case 'Tarifas y portafolio':
        widgets.addAll([
          const InProjectSection(
            title: 'Roberto Vargas',
            subtitle: 'Soldadura y estructuras metálicas',
            child: InProjectStatus(
              label: 'Disponible',
              color: InProjectColors.success,
            ),
          ),
          const InProjectSection(
            title: 'Tarifas de referencia',
            child: Text(
              'Jornada: S/ 120.00\nPunto de soldadura: S/ 35.00\nMetro de estructura: S/ 45.00',
            ),
          ),
          const InProjectSection(
            title: 'Portafolio',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('Techo metálico')),
                Chip(label: Text('Rejas de cochera')),
              ],
            ),
          ),
          action(context, 'Editar perfil profesional'),
          OutlinedButton(
            onPressed: () => designAction(context),
            child: const Text('Agregar trabajo al portafolio'),
          ),
        ]);
      case 'Billetera y recarga':
      case 'Cobros del proveedor':
        widgets.addAll([
          const InProjectSection(
            title: 'Saldo disponible',
            subtitle: 'Montos de ejemplo',
            child: Text(
              'S/ 150.00',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: InProjectColors.navy,
              ),
            ),
          ),
          const InProjectSection(
            title: 'Fondos en custodia',
            child: Text('S/ 480.00 · Trabajo en ejecución'),
          ),
          if (title == 'Billetera y recarga') ...[
            field('Monto de recarga', 'S/ 330.00'),
            field('Código de aprobación de Yape', '849201'),
          ],
          action(
            context,
            title == 'Billetera y recarga'
                ? 'Revisar recarga'
                : 'Ver movimientos',
          ),
          const SizedBox(height: 16),
          const Text(
            'Referencia visual. No realiza recargas, retiros ni pagos.',
          ),
        ]);
      case 'Ayuda y asesor':
        widgets.addAll([
          Text(
            '¿Cómo podemos ayudarte?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          for (final question in [
            'Tengo un problema con mi proyecto',
            'El profesional se retrasó',
            'Necesito revisar un pago',
          ])
            Card(
              child: ListTile(
                title: Text(question),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => designAction(context),
              ),
            ),
          const SizedBox(height: 20),
          field('Escribe tu consulta'),
          action(context, 'Solicitar llamada con un asesor'),
        ]);
      case 'Panel de administración':
      case 'Validación de publicaciones':
      case 'Reportes y sanciones':
        widgets.addAll([
          const InProjectSection(
            title: 'Resumen de atención',
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                InProjectStatus(label: '8 pendientes'),
                InProjectStatus(
                  label: '3 reportes',
                  color: InProjectColors.error,
                ),
              ],
            ),
          ),
          const InProjectSection(
            title: 'Oferta: Red de gas natural',
            subtitle: 'Pendiente de revisión',
            child: Text('Revisar documentación y datos de la publicación.'),
          ),
          action(context, 'Revisar publicación'),
          OutlinedButton(
            onPressed: () => designAction(context),
            child: const Text('Solicitar corrección'),
          ),
          const SizedBox(height: 16),
          const InProjectSection(
            title: 'Reporte de usuario',
            subtitle: 'Revisión pendiente',
            child: Text(
              'El detalle y las acciones requieren autorización del rol correspondiente.',
            ),
          ),
        ]);
      case 'Mediación y resolución':
        widgets.addAll([
          const InProjectStatus(label: 'Caso en revisión'),
          const SizedBox(height: 20),
          const InProjectSection(
            title: 'Retraso en techo metálico',
            subtitle: 'Conversación del caso',
            child: Text(
              'Cliente: el trabajo no terminó en la fecha acordada.\n\nProveedor: solicita una ampliación del plazo.\n\nMediador: revisa las evidencias de ambas partes.',
            ),
          ),
          const InProjectSection(
            title: 'Opciones de resolución',
            child: Text(
              '• Ampliación del plazo\n• Reembolso al cliente\n• Acuerdo proporcional',
            ),
          ),
          action(context, 'Revisar acuerdo'),
        ]);
      default:
        widgets.add(const Text('Pantalla de referencia'));
    }
    return InProjectReferencePage(title: title, children: widgets);
  }
}
