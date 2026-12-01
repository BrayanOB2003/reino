import '../core/cell.dart';
import '../core/tile_pos.dart';

/// Tipos de edificio que construye el jugador. (Forja, cuartel, etc. llegan en la fase 3.)
enum BuildingKind { house }

/// Un edificio colocado en el mapa: en obras o terminado.
class Building {
  Building({required this.id, required this.kind, required this.cell, required this.width, required this.height});

  final int id;
  final BuildingKind kind;

  /// Celda superior izquierda de lo que ocupa.
  final Cell cell;
  final int width;
  final int height;

  /// Segundos de trabajo acumulados por los constructores.
  double progress = 0;
  bool done = false;

  /// Constructor que ocupa cada sitio de trabajo (celda) alrededor de la obra.
  final Map<Cell, int> builders = {};

  /// Centro de lo que ocupa, en tiles.
  TilePos get center => TilePos(cell.x + width / 2, cell.y + height / 2);

  bool occupies(Cell c) => c.x >= cell.x && c.x < cell.x + width && c.y >= cell.y && c.y < cell.y + height;

  /// Celdas alrededor de la obra desde las que se trabaja: la fila de debajo y los dos lados.
  Iterable<Cell> get workSpots sync* {
    for (var x = cell.x; x < cell.x + width; x++) {
      yield Cell(x, cell.y + height);
    }
    for (var y = cell.y; y < cell.y + height; y++) {
      yield Cell(cell.x - 1, y);
      yield Cell(cell.x + width, y);
    }
  }

  void release(int pawnId) => builders.removeWhere((_, id) => id == pawnId);
}
