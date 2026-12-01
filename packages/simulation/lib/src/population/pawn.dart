import '../core/tile_pos.dart';

/// Qué está haciendo un peón. El dibujo elige la animación a partir de esto.
enum PawnState { idle, walkingToWork, working, carrying }

class Pawn {
  Pawn({required this.id, required this.pos});

  final int id;
  TilePos pos;

  /// Hacia dónde mira: true = izquierda (el sprite se voltea).
  bool facingLeft = false;

  PawnState state = PawnState.idle;
  int carrying = 0;
  int? treeId;

  /// Segundos acumulados en el trabajo actual.
  double workTimer = 0;
}
