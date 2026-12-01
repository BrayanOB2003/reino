import 'package:simulation/simulation.dart';

/// Equilibrio de los tests: números redondos para poder calcular a mano.
const testBalance = Balance(
  ticksPerSecond: 10,
  pawnSpeed: 1,
  carryCapacity: 3,
  gather: {
    Resource.wood: GatherBalance(secondsPerUnit: 2, amountPerNode: 6),
    Resource.gold: GatherBalance(secondsPerUnit: 2, amountPerNode: 6),
    Resource.meat: GatherBalance(secondsPerUnit: 2, amountPerNode: 4),
  },
  treeRegrowSeconds: 30,
  sheepBreedSeconds: 10,
  sheepMax: 10,
  sheepSpeed: 0.5,
);

/// Mapa a partir de un dibujo: '.' hierba, '~' agua, 'R' roca, 'T' árbol, 'G' oro,
/// 'S' oveja, 'C' castillo (1×1; su puerta es la celda de debajo).
GameMap mapFrom(List<String> rows) {
  final grid = TileGrid.fromAscii([for (final r in rows) r.replaceAll('~', '#')]);
  final entities = <MapEntity>[];
  const kinds = {
    'C': EntityKind.castle,
    'T': EntityKind.tree,
    'G': EntityKind.gold,
    'S': EntityKind.sheep,
    'R': EntityKind.rock,
  };
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      final kind = kinds[rows[y][x]];
      if (kind != null) entities.add(MapEntity(kind, Cell(x, y)));
    }
  }
  return GameMap(grid: grid, entities: entities, pasture: CellRect(0, 0, rows.first.length - 1, rows.length - 1));
}

/// Equilibrio con población y casas (fase 2).
const growthBalance = Balance(
  ticksPerSecond: 10,
  pawnSpeed: 1,
  carryCapacity: 3,
  gather: {
    Resource.wood: GatherBalance(secondsPerUnit: 2, amountPerNode: 6),
    Resource.gold: GatherBalance(secondsPerUnit: 2, amountPerNode: 6),
    Resource.meat: GatherBalance(secondsPerUnit: 2, amountPerNode: 4),
  },
  treeRegrowSeconds: 30,
  sheepBreedSeconds: 1000,
  sheepMax: 10,
  sheepSpeed: 0.5,
  startingPawns: 3,
  startingStock: {Resource.wood: 20, Resource.meat: 4},
  castlePopulation: 5,
  pawnSpawnSeconds: 5,
  pawnMeatCost: 2,
  buildings: {
    BuildingKind.house: BuildingBalance(
      cost: {Resource.wood: 10},
      buildSeconds: 10,
      width: 2,
      height: 2,
      population: 4,
    ),
  },
);

/// Mapa abierto de 12×8 con el castillo arriba a la izquierda (puerta en (0,1)).
GameMap openMap() => mapFrom([
      'C...........',
      '............',
      '............',
      '............',
      '............',
      '............',
      '............',
      '............',
    ]);
