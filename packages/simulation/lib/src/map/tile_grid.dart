import 'dart:typed_data';

import '../core/cell.dart';

/// Cuadrícula de celdas transitables (agua, rocas, árboles y edificios bloquean).
class TileGrid {
  TileGrid(this.width, this.height) : _walkable = Uint8List(width * height);

  final int width;
  final int height;
  final Uint8List _walkable;

  bool inside(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  bool isWalkable(int x, int y) => inside(x, y) && _walkable[y * width + x] == 1;

  bool isWalkableCell(Cell c) => isWalkable(c.x, c.y);

  void setWalkable(int x, int y, bool walkable) {
    if (inside(x, y)) _walkable[y * width + x] = walkable ? 1 : 0;
  }

  /// Todas las celdas transitables (para elegir destinos al azar).
  List<Cell> walkableCells() => [
        for (var y = 0; y < height; y++)
          for (var x = 0; x < width; x++)
            if (_walkable[y * width + x] == 1) Cell(x, y),
      ];

  /// Crea una cuadrícula a partir de un dibujo de texto: '.' transitable, '#' bloqueado.
  /// Útil en tests.
  factory TileGrid.fromAscii(List<String> rows) {
    final grid = TileGrid(rows.first.length, rows.length);
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        grid.setWalkable(x, y, rows[y][x] != '#');
      }
    }
    return grid;
  }
}
