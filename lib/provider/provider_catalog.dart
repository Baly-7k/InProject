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
/// Almacena únicamente la URL de descarga de Firebase Storage (con lectura
/// compatible hacia atrás si existiera `imageBase64` heredado).
class PortfolioItem {
  const PortfolioItem({
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  final String title;
  final String description;
  final String imageUrl;

  factory PortfolioItem.fromMap(Map<String, dynamic> map) {
    return PortfolioItem(
      title: map['title']?.toString() ?? 'Obra realizada',
      description: map['description']?.toString() ?? '',
      imageUrl: (map['imageUrl'] ?? map['imageBase64'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'title': title,
        'description': description,
        'imageUrl': imageUrl,
      };
}

/// Lectura unificada de datos del proveedor desde `users/{uid}` compatible tanto
/// con la estructura anidada `proveedor.*` (permitida en `firebase.rules`)
/// como con campos raíz heredados (`provider*`).
class ProviderUserData {
  ProviderUserData._({
    required this.category,
    required this.professions,
    required this.coverageAllPeru,
    required this.departments,
    required this.districts,
    required this.accredited,
    required this.available,
    required this.rates,
    required this.portfolio,
  });

  factory ProviderUserData.fromUserData(Map<String, dynamic> data) {
    final nested = data['proveedor'] is Map<String, dynamic>
        ? data['proveedor'] as Map<String, dynamic>
        : (data['proveedor'] is Map
            ? Map<String, dynamic>.from(data['proveedor'] as Map)
            : const <String, dynamic>{});

    final rawProfessions =
        nested['professions'] ?? data['providerProfessions'] ?? <dynamic>[];
    final rawDepartments =
        nested['departments'] ?? data['providerDepartments'] ?? <dynamic>[];
    final rawRates = nested['rates'] ?? data['providerRates'] ?? <dynamic>[];
    final rawPortfolio =
        nested['portfolio'] ?? data['providerPortfolio'] ?? <dynamic>[];

    return ProviderUserData._(
      category: (nested['category'] ?? data['providerCategory'])?.toString(),
      professions: rawProfessions is List
          ? rawProfessions.map((e) => e.toString()).toList()
          : <String>[],
      coverageAllPeru: (nested['coverageAllPeru'] ??
              data['providerCoverageAllPeru']) ==
          true,
      departments: rawDepartments is List
          ? rawDepartments.map((e) => e.toString()).toList()
          : <String>[],
      districts:
          (nested['districts'] ?? data['providerDistricts'])?.toString() ?? '',
      accredited:
          (nested['accredited'] ?? data['providerAccredited']) == true,
      available:
          (nested['available'] ?? data['providerAvailable']) as bool? ?? true,
      rates: rawRates is List
          ? rawRates
              .whereType<Map>()
              .map((m) => ProviderRate.fromMap(Map<String, dynamic>.from(m)))
              .toList()
          : <ProviderRate>[],
      portfolio: rawPortfolio is List
          ? rawPortfolio
              .whereType<Map>()
              .map((m) => PortfolioItem.fromMap(Map<String, dynamic>.from(m)))
              .toList()
          : <PortfolioItem>[],
    );
  }

  final String? category;
  final List<String> professions;
  final bool coverageAllPeru;
  final List<String> departments;
  final String districts;
  final bool accredited;
  final bool available;
  final List<ProviderRate> rates;
  final List<PortfolioItem> portfolio;
}
