import '../core/geo.dart';

/// Categoría con la que se filtra y se agrupa el catálogo.
///
/// La API trae más nombres, pero D-23 los reduce a tres valores estables para
/// no atar la UI al texto del backend.
enum BuildingCategory {
  /// Docencia: aulas y laboratorios.
  academico,

  /// Gestión administrativa y oficinas.
  administrativo,

  /// Resto del campus: áreas comunes, servicios y talleres.
  servicios,
}

/// Etiqueta legible y parseo de la categoría.
extension BuildingCategoryX on BuildingCategory {
  /// Nombre en español que se muestra en la ficha y en los filtros.
  String get label => switch (this) {
    BuildingCategory.academico => 'Académico',
    BuildingCategory.administrativo => 'Administrativo',
    BuildingCategory.servicios => 'Servicios',
  };

  /// Convierte el valor guardado en el catálogo legacy de assets.
  ///
  /// Cualquier valor desconocido cae en [BuildingCategory.academico]; el camino
  /// v2 no usa esto, clasifica por `categoria.nombre` en el mapeador.
  static BuildingCategory parse(String? raw) => switch (raw) {
    'administrativo' => BuildingCategory.administrativo,
    'servicios' => BuildingCategory.servicios,
    _ => BuildingCategory.academico,
  };
}

/// Tipo de punto GPS de un edificio, en el vocabulario del contrato v2.
///
/// Modo A solo usa las entradas; el perímetro queda para geocercado y dibujo
/// (invariante 3).
enum CoordinateType {
  /// Acceso que orienta el Modo A cuando existe.
  entradaPrincipal,

  /// Acceso alternativo; se usa si no hay principal.
  entradaSecundaria,

  /// Vértice de la huella del edificio; nunca es destino de la aguja.
  perimetro,
}

/// Utilidades sobre [CoordinateType].
extension CoordinateTypeX on CoordinateType {
  /// `true` si el punto es un acceso y por tanto destino válido de la aguja.
  bool get isEntrance => this != CoordinateType.perimetro;

  /// Traduce `tipo_punto` de Orionis al enum local.
  ///
  /// Lo desconocido se trata como [CoordinateType.entradaPrincipal] para no
  /// perder un acceso real por un valor nuevo del backend.
  static CoordinateType parse(String? raw) => switch (raw) {
    'ENTRADA_SECUNDARIA' => CoordinateType.entradaSecundaria,
    'PERIMETRO' => CoordinateType.perimetro,
    _ => CoordinateType.entradaPrincipal,
  };
}

/// Punto geográfico de un edificio junto con su papel (acceso o perímetro).
class BuildingCoordinate {
  /// Punto del edificio: su papel y sus coordenadas en grados decimales.
  const BuildingCoordinate({
    required this.type,
    required this.lat,
    required this.lng,
  });

  /// Lee el formato del catálogo legacy de assets (`tipo`, `lat`, `lng`).
  factory BuildingCoordinate.fromJson(Map<String, dynamic> json) =>
      BuildingCoordinate(
        type: CoordinateTypeX.parse(json['tipo'] as String?),
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );

  /// Papel del punto: acceso (destino de la aguja) o vértice de perímetro.
  final CoordinateType type;

  /// Latitud en grados decimales, en el orden que entrega la API.
  final double lat;

  /// Longitud en grados decimales, en el orden que entrega la API.
  final double lng;

  /// Vista mínima que consumen las funciones geodésicas de `core/geo.dart`.
  GeoPoint get point => GeoPoint(lat, lng);
}

/// Huella del edificio para el mapa isométrico, en metros locales (D-21).
///
/// Sale de la caja del perímetro respecto al origen del catálogo; es `null`
/// cuando el perímetro no alcanza para formar un polígono.
class MapFootprint {
  /// Huella isométrica en metros locales; todos sus campos son obligatorios.
  const MapFootprint({
    required this.east,
    required this.north,
    required this.width,
    required this.depth,
    required this.height,
  });

  /// Lee el bloque `mapa` del catálogo legacy de assets.
  factory MapFootprint.fromJson(Map<String, dynamic> json) => MapFootprint(
    east: (json['este'] as num).toDouble(),
    north: (json['norte'] as num).toDouble(),
    width: (json['ancho'] as num).toDouble(),
    depth: (json['fondo'] as num).toDouble(),
    height: (json['alto'] as num).toDouble(),
  );

  /// Desplazamiento de la huella hacia el este, en metros, desde el origen.
  final double east;

  /// Desplazamiento de la huella hacia el norte, en metros, desde el origen.
  final double north;

  /// Ancho de la planta en metros; define la base del volumen dibujado.
  final double width;

  /// Fondo de la planta en metros; define la base del volumen dibujado.
  final double depth;

  /// Altura en metros con la que se levanta el volumen isométrico.
  final double height;
}

/// Edificio del campus ya normalizado para navegación y ficha.
///
/// Es inmutable: ambos orígenes (assets legacy y `/sincronizar_v2`) lo
/// construyen una vez y el resto de la app solo lo lee.
class Building {
  /// Edificio completo; qué campos remotos trae depende del origen.
  const Building({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.category,
    required this.areaLabel,
    required this.hours,
    required this.coverageRadiusM,
    required this.dependencies,
    required this.tags,
    required this.photoAsset,
    required this.videoAsset,
    this.footprint,
    this.photoUrl,
    this.videoUrl,
    required this.coordinates,
  });

  /// Lee el catálogo legacy de assets (`assets/data/edificios.json`).
  ///
  /// Solo para ese formato: el v2 de Orionis se construye en
  /// `catalogFromSincronizarV2`, que deriva huella y URLs de otro modo.
  factory Building.fromJson(Map<String, dynamic> json) => Building(
    id: json['id'] as String,
    code: json['codigo'] as String,
    name: json['nombre'] as String,
    description: json['descripcion'] as String,
    category: BuildingCategoryX.parse(json['categoria'] as String?),
    areaLabel: json['area'] as String? ?? '',
    hours: json['horarios'] as String? ?? '',
    coverageRadiusM: (json['radio_cobertura_m'] as num?)?.toDouble() ?? 20,
    dependencies: List<String>.from(json['dependencias'] as List? ?? const []),
    tags: List<String>.from(json['etiquetas'] as List? ?? const []),
    photoAsset: json['foto'] as String?,
    videoAsset: json['video'] as String?,
    footprint: MapFootprint.fromJson(json['mapa'] as Map<String, dynamic>),
    coordinates: (json['coordenadas'] as List)
        .map(
          (item) => BuildingCoordinate.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
  );

  /// Identificador estable del edificio; clave para listas y persistencia.
  final String id;

  /// Código corto que se muestra en el mapa y también se puede buscar.
  final String code;

  /// Nombre visible del edificio.
  final String name;

  /// Texto largo de la ficha.
  final String description;

  /// Categoría ya normalizada con la que se filtra en la UI.
  final BuildingCategory category;

  /// Zona o área del campus; cadena vacía si el origen no la trae.
  final String areaLabel;

  /// Horario de atención como texto libre; cadena vacía si falta.
  final String hours;

  /// Radio de cobertura del geocercado en metros.
  ///
  /// Es la distancia del Modo B y el techo del Modo A (invariante 2); el
  /// valor por defecto de 20 m solo aplica cuando el origen no lo publica.
  final double coverageRadiusM;

  /// Dependencias o servicios que atiende el edificio; entran en la búsqueda.
  final List<String> dependencies;

  /// Etiquetas libres del edificio; entran en la búsqueda.
  final List<String> tags;

  /// Ruta de asset local de la foto; solo la usa el catálogo legacy.
  final String? photoAsset;

  /// Ruta de asset local del video; solo la usa el catálogo legacy.
  final String? videoAsset;

  /// Huella para el mapa isométrico; `null` si el perímetro no basta.
  final MapFootprint? footprint;

  /// URL remota de la foto (catálogo v2); la resuelve `MediaCache`.
  final String? photoUrl;

  /// URL remota del video (catálogo v2); la resuelve `MediaCache`.
  final String? videoUrl;

  /// Todos los puntos del edificio: accesos y vértices de perímetro.
  final List<BuildingCoordinate> coordinates;

  /// Accesos del edificio, sin los vértices de perímetro.
  ///
  /// La aguja solo apunta a `ENTRADA_*` (invariante 3); se recalcula en cada
  /// llamada porque la lista es corta y así no se guarda estado derivado.
  List<BuildingCoordinate> get entrances =>
      coordinates.where((coordinate) => coordinate.type.isEntrance).toList();

  /// Acceso que orienta el Modo A: la `ENTRADA_PRINCIPAL`, la primera entrada
  /// si no hay principal, o `null` si el edificio no tiene accesos.
  BuildingCoordinate? get mainEntrance {
    final entranceList = entrances;
    for (final entrance in entranceList) {
      if (entrance.type == CoordinateType.entradaPrincipal) return entrance;
    }
    return entranceList.isEmpty ? null : entranceList.first;
  }

  /// Texto plano del edificio listo para buscar.
  ///
  /// Une código, nombre, área, descripción, horario, dependencias y etiquetas
  /// ya normalizados, para que [matches] compare contra una sola cadena.
  String get searchText => foldForSearch(
    [
      code,
      name,
      areaLabel,
      description,
      hours,
      ...dependencies,
      ...tags,
    ].join(' '),
  );

  /// `true` si todas las palabras de [query] aparecen en [searchText].
  ///
  /// Es un AND por palabra y no una subcadena exacta: el orden no importa y
  /// una consulta vacía devuelve `true` para no filtrar la lista.
  bool matches(String query) {
    final folded = foldForSearch(query.trim());
    if (folded.isEmpty) return true;
    final haystack = searchText;
    return folded.split(RegExp(r'\s+')).every(haystack.contains);
  }
}

/// Búsqueda insensible a mayúsculas y acentos ("rectoria" encuentra "Rectoría").
String foldForSearch(String input) {
  const replacements = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  final buffer = StringBuffer();
  for (final char in input.toLowerCase().split('')) {
    buffer.write(replacements[char] ?? char);
  }
  return buffer.toString();
}

/// Catálogo de edificios más la versión y el origen del mapa.
///
/// El origen viaja dentro del catálogo en vez de recalcularse en cada pantalla:
/// todos los consumidores (mapa, huella, geocercado) deben usar el mismo centro
/// para que las distancias y el dibujo isométrico coincidan (D-22/D-26).
class Catalog {
  /// Catálogo con su lista de edificios y el origen opcional del mapa.
  const Catalog({
    required this.version,
    required this.buildings,
    this.originLat,
    this.originLng,
    this.skipped = 0,
  });

  /// Lee el catálogo legacy de assets.
  ///
  /// Solo interpreta `version` y `edificios`: el origen y [skipped] quedan en
  /// sus valores por defecto porque ese formato no los trae, y el catálogo v2
  /// se construye en el mapeador de la API.
  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
    version: json['version'] as String? ?? '',
    buildings: (json['edificios'] as List)
        .map((item) => Building.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );

  /// Versión publicada del catálogo; permite saber si el origen cambió.
  final String version;

  /// Edificios ya normalizados; nunca es `null`, puede quedar vacío.
  final List<Building> buildings;

  /// Latitud del centro del catálogo (promedio de los puntos de la API).
  final double? originLat;

  /// Longitud del centro del catálogo (promedio de los puntos de la API).
  final double? originLng;

  /// Edificios descartados por no traer coordenadas (D-20).
  final int skipped;
}
