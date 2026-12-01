import '../core/tile_pos.dart';

/// Árbol: da madera hasta quedar como tocón.
class Tree {
  Tree({required this.id, required this.pos, required this.wood});

  final int id;
  final TilePos pos;
  int wood;

  bool get isStump => wood <= 0;
}
