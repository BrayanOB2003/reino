import '../core/realm.dart';
import '../core/tile_pos.dart';
import '../population/pawn.dart';
import '../resources/resource.dart';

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

void setPath(Realm realm, Pawn pawn, List<TilePos> path) {
  pawn.path = path;
  pawn.pathIndex = 0;
  pawn.pathVersion = realm.gridVersion;
}

/// Si el mapa cambió (p. ej. se colocó una obra) desde que el peón calculó su camino,
/// lo recalcula hasta el mismo destino. Devuelve false si ya no se puede llegar.
bool refreshPath(Realm realm, Pawn pawn) {
  if (!pawn.hasPath || pawn.pathVersion == realm.gridVersion) return true;
  final path = realm.pathTo(pawn.pos, pawn.path.last);
  if (path == null) return false;
  setPath(realm, pawn, path);
  return true;
}

/// Manda al peón a entregar lo que lleva en el castillo.
void goDeliver(Realm realm, Pawn pawn) {
  final path = realm.pathTo(pawn.pos, realm.door.center);
  if (path == null) {
    pawn.state = PawnState.idle; // atrapado: lo intentará en el siguiente paso
    return;
  }
  setPath(realm, pawn, path);
  pawn.state = PawnState.carrying;
}

/// Paso de un peón que lleva carga (sea cual sea su oficio ahora): camina y entrega.
void updateCarrying(Realm realm, Pawn pawn) {
  if (followPath(pawn, realm.balance.pawnSpeed * realm.balance.secondsPerTick)) {
    realm.deliver(pawn.cargo ?? Resource.wood, pawn.carrying);
    pawn.carrying = 0;
    pawn.cargo = null;
    pawn.state = PawnState.idle;
  }
}
