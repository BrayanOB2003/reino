import '../core/realm.dart';
import '../population/pawn.dart';
import 'movement.dart';

/// Prueba de rendimiento (fase 0): camina con A* a una celda transitable al azar, y repite.
void updateWanderer(Realm realm, Pawn pawn) {
  switch (pawn.state) {
    case PawnState.idle:
      final cells = realm.walkableCells;
      final target = cells[realm.rng.nextInt(cells.length)];
      final path = realm.pathTo(pawn.pos, target.center);
      if (path == null) return;
      setPath(realm, pawn, path);
      pawn.state = PawnState.walkingToWork;
    case PawnState.walkingToWork:
      if (followPath(pawn, realm.balance.pawnSpeed * realm.balance.secondsPerTick)) {
        pawn.state = PawnState.idle;
      }
    case PawnState.working:
    case PawnState.carrying:
      pawn.state = PawnState.idle;
  }
}
