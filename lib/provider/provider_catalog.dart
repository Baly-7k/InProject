import 'package:material_ui/material_ui.dart';

/// Paleta oficial de InProject definida en el informe funcional y Figma.
const Color providerNavy = Color(0xFF031B35);
const Color providerOrange = Color(0xFFFFA500);
const Color providerBackground = Color(0xFFF4F6FA);
const Color providerMutedText = Color(0xFF65758B);
const Color providerBorderColor = Color(0xFFDCE3EE);

/// Contenedor estándar con borde completo y esquinas redondeadas sin recortes.
class ProviderBox extends StatelessWidget {
  const ProviderBox({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.borderColor = providerBorderColor,
    this.borderWidth = 1.2,
    this.radius = 14,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = padding != null ? Padding(padding: padding!, child: child) : child;
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        color: color,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(
                borderRadius: borderRadius,
                onTap: onTap,
                child: content,
              ),
      ),
    );
  }
}

/// Categorías técnicas y profesiones oficiales (Anexo del documento mockup2).
const Map<String, List<String>> providerCategoriesCatalog =
    <String, List<String>>{
  'Albañilería y obra gruesa': <String>[
    'Albañil',
    'Maestro de obra',
    'Operario de construcción',
    'Peón de construcción',
    'Fierrero',
    'Encofrador',
    'Concretista',
    'Tarrajeador',
    'Picapedrero',
    'Drywallero',
    'Ladrillero',
  ],
  'Acabados y revestimientos': <String>[
    'Mayoliquero',
    'Enchapeador',
    'Porcelanatista',
    'Marmolista',
    'Pulidor de pisos',
    'Instalador de pisos',
    'Parquetero',
    'Pintor',
    'Estucador',
    'Empastador',
    'Yesero',
    'Instalador de papel tapiz',
    'Impermeabilizador',
  ],
  'Instalaciones eléctricas y electrónicas': <String>[
    'Electricista',
    'Instalador de tableros eléctricos',
    'Técnico en iluminación',
    'Técnico en cableado estructurado',
    'Técnico en cámaras de seguridad',
    'Técnico en alarmas',
    'Técnico en domótica',
    'Técnico en sistemas contra incendios',
    'Técnico en puesta a tierra',
    'Técnico en energía solar',
  ],
  'Instalaciones sanitarias y gas': <String>[
    'Gasfitero',
    'Instalador sanitario',
    'Técnico en tuberías',
    'Instalador de bombas de agua',
    'Técnico en cisternas y tanques',
    'Técnico en redes de gas',
    'Técnico en sistemas de bombeo',
    'Técnico en drenaje',
  ],
  'Carpintería, metalmecánica y estructuras': <String>[
    'Carpintero',
    'Ebanista',
    'Instalador de melamina',
    'Soldador',
    'Herrero',
    'Cerrajero',
    'Metalero',
    'Montajista de estructuras',
    'Aluminiero',
    'Vidriero',
    'Instalador de policarbonato',
    'Techador',
  ],
  'Climatización, refrigeración y ventilación': <String>[
    'Técnico en aire acondicionado',
    'Técnico en refrigeración',
    'Instalador HVAC',
    'Técnico en ductos',
    'Técnico en extracción',
    'Técnico en calefacción',
  ],
  'Techos, fachadas y trabajos exteriores': <String>[
    'Instalador de coberturas',
    'Fachadista',
    'Instalador de drywall exterior',
    'Instalador de cercos',
    'Paisajista',
    'Jardinero',
    'Instalador de adoquines',
    'Constructor de piscinas',
    'Técnico en impermeabilización',
  ],
  'Demoliciones y mantenimiento': <String>[
    'Demolicionista',
    'Técnico en perforación',
    'Operario de corte de concreto',
    'Técnico en mantenimiento de edificios',
    'Técnico en mantenimiento de puertas',
    'Técnico en mantenimiento de ascensores',
    'Técnico en bombas y motores',
    'Técnico en limpieza de obras',
    'Técnico en control de plagas',
  ],
  'Especialidades técnicas complementarias': <String>[
    'Dibujante técnico',
    'Modelador BIM',
    'Diseñador de interiores',
    'Técnico en arquitectura',
    'Técnico en estructuras',
    'Instalador de sistemas de seguridad',
    'Técnico en automatización',
    'Instalador de paneles acústicos',
    'Técnico en fibra óptica',
    'Técnico en señalización',
  ],
};

/// Lista de los 24 departamentos del Perú para selección de cobertura.
const List<String> peruDepartments = <String>[
  'Amazonas',
  'Áncash',
  'Apurímac',
  'Arequipa',
  'Ayacucho',
  'Cajamarca',
  'Cusco',
  'Huancavelica',
  'Huánuco',
  'Ica',
  'Junín',
  'La Libertad',
  'Lambayeque',
  'Lima',
  'Loreto',
  'Madre de Dios',
  'Moquegua',
  'Pasco',
  'Piura',
  'Puno',
  'San Martín',
  'Tacna',
  'Tumbes',
  'Ucayali',
];
