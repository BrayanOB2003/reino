import 'tile_pos.dart';

/// Una celda de la cuadrícula de 64 px (coordenadas enteras).
class Cell {
  const Cell(this.x, this.y);

  final int x;
  final int y;

  /// Centro de la celda en tiles.
  TilePos get center => TilePos(x + 0.5, y + 0.5);

  static Cell of(TilePos pos) => Cell(pos.x.floor(), pos.y.floor());

  @override
  bool operator ==(Object other) => other is Cell && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '[$x, $y]';
}
