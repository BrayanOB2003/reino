import '../core/realm.dart';
import '../core/tile_pos.dart';
import '../population/pawn.dart';
import '../resources/resource.dart';
import '../resources/tree.dart';

/// Oficio de leñador: va al árbol más cercano con madera, tala, carga hasta
/// [Balance.carryCapacity] y entrega en el castillo.
void updateWoodcutter(Realm realm, Pawn pawn) {
  final balance = realm.balance;
  final dt = balance.secondsPerTick;
  final step = balance.pawnSpeed * dt;
  switch (pawn.state) {
    case PawnState.idle:
      final tree = _nearestTreeWithWood(realm, pawn.pos);
      if (tree != null) {
        pawn.treeId = tree.id;
        pawn.state = PawnState.walkingToWork;
      }
    case PawnState.walkingToWork:
      final tree = realm.trees[pawn.treeId!];
      if (tree.isStump) {
        pawn.state = pawn.carrying > 0 ? PawnState.carrying : PawnState.idle;
        return;
      }
      // Se trabaja a un lado del árbol (los sprites solo miran a los lados).
      final spot = TilePos(tree.pos.x + (pawn.pos.x <= tree.pos.x ? -0.6 : 0.6), tree.pos.y);
      _walk(pawn, spot, step);
      if (pawn.pos.distanceTo(spot) == 0) {
        pawn.facingLeft = spot.x > tree.pos.x;
        pawn.state = PawnState.working;
        pawn.workTimer = 0;
      }
    case PawnState.working:
      final tree = realm.trees[pawn.treeId!];
      pawn.workTimer += dt;
      if (pawn.workTimer >= balance.chopSecondsPerUnit && !tree.isStump) {
        pawn.workTimer -= balance.chopSecondsPerUnit;
        tree.wood--;
        pawn.carrying++;
      }
      if (pawn.carrying >= balance.carryCapacity || tree.isStump) {
        pawn.state = PawnState.carrying;
      }
    case PawnState.carrying:
      _walk(pawn, realm.castle, step);
      if (pawn.pos.distanceTo(realm.castle) == 0) {
        realm.stock[Resource.wood] = realm.stock[Resource.wood]! + pawn.carrying;
        pawn.carrying = 0;
        pawn.state = PawnState.idle;
      }
  }
}

void _walk(Pawn pawn, TilePos target, double step) {
  if (target.x != pawn.pos.x) pawn.facingLeft = target.x < pawn.pos.x;
  pawn.pos = pawn.pos.moveTowards(target, step);
}

Tree? _nearestTreeWithWood(Realm realm, TilePos from) {
  Tree? best;
  for (final tree in realm.trees) {
    if (tree.isStump) continue;
    if (best == null || from.distanceTo(tree.pos) < from.distanceTo(best.pos)) best = tree;
  }
  return best;
}
