import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';

/// Alias de la paleta compartida del proyecto (`lib/design/brand.dart`).
const Color providerNavy = InProjectColors.navy;
const Color providerOrange = InProjectColors.orange;
const Color providerBackground = InProjectColors.background;
const Color providerMutedText = InProjectColors.muted;
const Color providerBorderColor = InProjectColors.border;

/// Contenedor estándar con borde completo y esquinas redondeadas sin recortes.
class ProviderBox extends StatelessWidget {
  const ProviderBox({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.borderColor = providerBorderColor,
    this.borderWidth = 1.2,
    this.radius = InProjectSpacing.radius,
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
    final content =
        padding != null ? Padding(padding: padding!, child: child) : child;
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

/// Unidades de trabajo oficiales (Anexo del documento mockup2).
const List<String> providerWorkUnits = <String>[
  'Jornada (8h)',
  'm²',
  'ml (metro lineal)',
  'und',
  'pie²',
  'punto',
];

/// Tarifa estándar registrada por el proveedor.
class ProviderRate {
  const ProviderRate({
    required this.concept,
    required this.unit,
    required this.price,
  });

  final String concept;
  final String unit;
  final double price;

  factory ProviderRate.fromMap(Map<String, dynamic> map) {
    return ProviderRate(
      concept: map['concept']?.toString() ?? '',
      unit: map['unit']?.toString() ?? 'und',
      price: (map['price'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'concept': concept,
        'unit': unit,
        'price': price,
      };
}

/// Elemento del portafolio de obras realizadas por el proveedor.
class PortfolioItem {
  const PortfolioItem({
    required this.title,
    required this.description,
    required this.imageBase64,
  });

  final String title;
  final String description;
  final String imageBase64;

  factory PortfolioItem.fromMap(Map<String, dynamic> map) {
    return PortfolioItem(
      title: map['title']?.toString() ?? 'Obra realizada',
      description: map['description']?.toString() ?? '',
      imageBase64: map['imageBase64']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'title': title,
        'description': description,
        'imageBase64': imageBase64,
      };
}
