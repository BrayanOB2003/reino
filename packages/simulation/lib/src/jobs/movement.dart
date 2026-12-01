import '../core/tile_pos.dart';
import '../population/pawn.dart';

/// Avanza al peón por su camino como mucho [step] tiles. Devuelve true al llegar al final.
bool followPath(Pawn pawn, double step) {
  var remaining = step;
  while (pawn.hasPath && remaining > 0) {
    final target = pawn.path[pawn.pathIndex];
    final d = pawn.pos.distanceTo(target);
    if (target.x != pawn.pos.x) pawn.facingLeft = target.x < pawn.pos.x;
    if (d <= remaining) {
      pawn.pos = target;
      remaining -= d;
      pawn.pathIndex++;
    } else {
      pawn.pos = pawn.pos.moveTowards(target, remaining);
      remaining = 0;
    }
  }
  return !pawn.hasPath;
}

void setPath(Pawn pawn, List<TilePos> path) {
  pawn.path = path;
  pawn.pathIndex = 0;
}
