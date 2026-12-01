import '../construction/building.dart';
import '../resources/resource.dart';

/// Ritmo de recolección de un recurso.
class GatherBalance {
  const GatherBalance({required this.secondsPerUnit, required this.amountPerNode});

  /// Segundos de trabajo para sacar una unidad.
  final double secondsPerUnit;

  /// Cuánto tiene un nodo (árbol, piedra de oro, oveja) al aparecer.
  final int amountPerNode;

  factory GatherBalance.fromJson(Map<String, dynamic> json) => GatherBalance(
        secondsPerUnit: (json['secondsPerUnit'] as num).toDouble(),
        amountPerNode: json['amountPerNode'] as int,
      );

  Map<String, dynamic> toJson() => {'secondsPerUnit': secondsPerUnit, 'amountPerNode': amountPerNode};
}

/// Datos de un tipo de edificio.
class BuildingBalance {
  const BuildingBalance({
    required this.cost,
    required this.buildSeconds,
    required this.width,
    required this.height,
    this.population = 0,
  });

  /// Recursos que se pagan al colocarlo.
  final Map<Resource, int> cost;

  /// Segundos de trabajo de un constructor para terminarlo (varios constructores suman).
  final double buildSeconds;

  /// Celdas que ocupa.
  final int width;
  final int height;

  /// Hueco de población que da al terminarse.
  final int population;

  factory BuildingBalance.fromJson(Map<String, dynamic> json) => BuildingBalance(
        cost: _resourceMap(json['cost'] as Map<String, dynamic>),
        buildSeconds: (json['buildSeconds'] as num).toDouble(),
        width: json['width'] as int,
        height: json['height'] as int,
        population: json['population'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'cost': {for (final e in cost.entries) e.key.name: e.value},
        'buildSeconds': buildSeconds,
        'width': width,
        'height': height,
        'population': population,
      };
}

Map<Resource, int> _resourceMap(Map<String, dynamic> json) =>
    {for (final e in json.entries) Resource.values.byName(e.key): e.value as int};

/// Números de equilibrio. Nunca se fijan en el código: se cargan de `balance.json`.
///
/// Las distancias van en tiles (64 px) y los tiempos en segundos.
class Balance {
  const Balance({
    required this.ticksPerSecond,
    required this.pawnSpeed,
    required this.carryCapacity,
    required this.gather,
    required this.treeRegrowSeconds,
    required this.sheepBreedSeconds,
    required this.sheepMax,
    required this.sheepSpeed,
    this.startingPawns = 0,
    this.startingStock = const {},
    this.castlePopulation = 0,
    this.pawnSpawnSeconds = 20,
    this.pawnMeatCost = 2,
    this.buildings = const {},
  });

  /// Pasos de simulación por segundo (fijos, para que sea determinista).
  final int ticksPerSecond;

  /// Velocidad de un peón, en tiles por segundo.
  final double pawnSpeed;

  /// Unidades que carga un peón por viaje.
  final int carryCapacity;

  /// Ritmo de recolección por recurso.
  final Map<Resource, GatherBalance> gather;

  /// Segundos que tarda un tocón en volver a ser árbol.
  final double treeRegrowSeconds;

  /// Cada cuántos segundos nace una oveja (si quedan al menos 2).
  final double sheepBreedSeconds;

  /// Máximo de ovejas vivas en el mapa.
  final int sheepMax;

  /// Velocidad de las ovejas al pastar, en tiles por segundo.
  final double sheepSpeed;

  /// Peones y recursos al empezar una partida nueva.
  final int startingPawns;
  final Map<Resource, int> startingStock;

  /// Hueco de población que da el castillo (las casas suman más).
  final int castlePopulation;

  /// Cada cuántos segundos nace un peón en el castillo, si hay hueco y carne.
  final double pawnSpawnSeconds;

  /// Carne que cuesta cada peón nuevo.
  final int pawnMeatCost;

  /// Edificios que se pueden construir.
  final Map<BuildingKind, BuildingBalance> buildings;

  double get secondsPerTick => 1 / ticksPerSecond;

  factory Balance.fromJson(Map<String, dynamic> json) => Balance(
        ticksPerSecond: json['ticksPerSecond'] as int,
        pawnSpeed: (json['pawnSpeed'] as num).toDouble(),
        carryCapacity: json['carryCapacity'] as int,
        gather: {
          for (final entry in (json['gather'] as Map<String, dynamic>).entries)
            Resource.values.byName(entry.key): GatherBalance.fromJson(entry.value as Map<String, dynamic>),
        },
        treeRegrowSeconds: (json['treeRegrowSeconds'] as num).toDouble(),
        sheepBreedSeconds: (json['sheepBreedSeconds'] as num).toDouble(),
        sheepMax: json['sheepMax'] as int,
        sheepSpeed: (json['sheepSpeed'] as num).toDouble(),
        startingPawns: json['startingPawns'] as int? ?? 0,
        startingStock: _resourceMap(json['startingStock'] as Map<String, dynamic>? ?? const {}),
        castlePopulation: json['castlePopulation'] as int? ?? 0,
        pawnSpawnSeconds: (json['pawnSpawnSeconds'] as num? ?? 20).toDouble(),
        pawnMeatCost: json['pawnMeatCost'] as int? ?? 2,
        buildings: {
          for (final entry in (json['buildings'] as Map<String, dynamic>? ?? const {}).entries)
            BuildingKind.values.byName(entry.key): BuildingBalance.fromJson(entry.value as Map<String, dynamic>),
        },
      );

  Map<String, dynamic> toJson() => {
        'ticksPerSecond': ticksPerSecond,
        'pawnSpeed': pawnSpeed,
        'carryCapacity': carryCapacity,
        'gather': {for (final e in gather.entries) e.key.name: e.value.toJson()},
        'treeRegrowSeconds': treeRegrowSeconds,
        'sheepBreedSeconds': sheepBreedSeconds,
        'sheepMax': sheepMax,
        'sheepSpeed': sheepSpeed,
        'startingPawns': startingPawns,
        'startingStock': {for (final e in startingStock.entries) e.key.name: e.value},
        'castlePopulation': castlePopulation,
        'pawnSpawnSeconds': pawnSpawnSeconds,
        'pawnMeatCost': pawnMeatCost,
        'buildings': {for (final e in buildings.entries) e.key.name: e.value.toJson()},
      };
}
