import 'package:tiled/tiled.dart';

import '../core/cell.dart';
import 'tile_grid.dart';

/// Tipos de entidad que se colocan en el mapa.
enum EntityKind { castle, tree, gold, sheep, rock }

/// Entidad colocada en el mapa (en celdas).
class MapEntity {
  const MapEntity(this.kind, this.cell, {this.width = 1, this.height = 1});

  final EntityKind kind;

  /// Celda superior izquierda.
  final Cell cell;
  final int width;
  final int height;
}

/// Rectángulo de celdas (incluye ambos extremos).
class CellRect {
  const CellRect(this.x0, this.y0, this.x1, this.y1);

  final int x0;
  final int y0;
  final int x1;
  final int y1;

  bool contains(Cell c) => c.x >= x0 && c.x <= x1 && c.y >= y0 && c.y <= y1;
}

/// Mapa listo para la simulación: celdas transitables, entidades y zonas.
///
/// No depende de Flame: se lee directamente del `.tmx` de Tiled (ver
/// `tools/maps/generate_test_map.py` para las convenciones).
class GameMap {
  /// Las entidades que ocupan celdas (todas menos las ovejas) se marcan como no transitables.
  GameMap({required this.grid, required this.entities, this.pasture}) {
    for (final e in entities) {
      if (e.kind == EntityKind.sheep) continue;
      for (var dy = 0; dy < e.height; dy++) {
        for (var dx = 0; dx < e.width; dx++) {
          grid.setWalkable(e.cell.x + dx, e.cell.y + dy, false);
        }
      }
    }
  }

  final TileGrid grid;
  final List<MapEntity> entities;
  final CellRect? pasture;

  Iterable<MapEntity> ofKind(EntityKind kind) => entities.where((e) => e.kind == kind);

  /// Puerta del castillo: la celda debajo del centro de su base.
  Cell get castleDoor {
    final castle = ofKind(EntityKind.castle).first;
    return Cell(castle.cell.x + castle.width ~/ 2, castle.cell.y + castle.height);
  }

  /// Lee un mapa de Tiled (`.tmx`).
  factory GameMap.fromTmx(String xml) {
    final map = TileMapParser.parseTmx(xml);
    final tile = map.tileWidth;
    final grid = TileGrid(map.width, map.height);

    final ground = map.layerByName('ground') as TileLayer;
    final data = ground.tileData!;
    for (var y = 0; y < map.height; y++) {
      for (var x = 0; x < map.width; x++) {
        grid.setWalkable(x, y, data[y][x].tile != 0);
      }
    }

    final entities = <MapEntity>[];
    for (final obj in (map.layerByName('entities') as ObjectGroup).objects) {
      final kind = EntityKind.values.asNameMap()[obj.name];
      if (kind == null) continue;
      entities.add(MapEntity(
        kind,
        Cell(obj.x ~/ tile, obj.y ~/ tile),
        width: (obj.width / tile).round().clamp(1, 99),
        height: (obj.height / tile).round().clamp(1, 99),
      ));
    }

    CellRect? pasture;
    final zones = map.layers.whereType<ObjectGroup>().where((l) => l.name == 'zones');
    if (zones.isNotEmpty) {
      for (final obj in zones.first.objects) {
        if (obj.name == 'pasture') {
          pasture = CellRect(obj.x ~/ tile, obj.y ~/ tile, (obj.x + obj.width) ~/ tile - 1,
              (obj.y + obj.height) ~/ tile - 1);
        }
      }
    }

    return GameMap(grid: grid, entities: entities, pasture: pasture);
  }
}
