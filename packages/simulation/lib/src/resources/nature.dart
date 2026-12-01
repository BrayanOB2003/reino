import '../core/cell.dart';
import '../core/realm.dart';
import 'resource_node.dart';

/// Lo que pasa solo en el mundo: los tocones vuelven a ser árboles, las ovejas pastan
/// y se reproducen.
class Nature {
  double _breedTimer = 0;

  void update(Realm realm) {
    final balance = realm.balance;
    final dt = balance.secondsPerTick;

    for (final node in realm.nodes) {
      switch (node.kind) {
        case NodeKind.tree:
          if (node.isEmpty) {
            node.regrowTimer += dt;
            if (node.regrowTimer >= balance.treeRegrowSeconds) {
              node.regrowTimer = 0;
              node.amount = node.maxAmount;
            }
          }
        case NodeKind.sheep:
          if (!node.removed && !node.slaughtered && node.slots.every((s) => s == null)) _wander(realm, node);
        case NodeKind.gold:
          break;
      }
    }

    // Reproducción: con al menos 2 ovejas vivas nace una cada cierto tiempo.
    _breedTimer += dt;
    if (_breedTimer >= balance.sheepBreedSeconds) {
      _breedTimer = 0;
      final alive = realm.nodes.where((n) => n.kind == NodeKind.sheep && !n.removed && !n.slaughtered).toList();
      if (alive.length >= 2 && alive.length < balance.sheepMax) {
        final mother = alive[realm.rng.nextInt(alive.length)];
        final spot = _freeCellNear(realm, Cell.of(mother.pos));
        if (spot != null) realm.spawnSheep(spot.center);
      }
    }
  }

  void _wander(Realm realm, ResourceNode sheep) {
    final balance = realm.balance;
    final target = sheep.wanderTarget;
    if (target == null) {
      // Pausa: de vez en cuando elige un sitio cercano de la pradera.
      if (realm.rng.nextDouble() < balance.secondsPerTick / 3) {
        final from = Cell.of(sheep.pos);
        final to = Cell(from.x + realm.rng.nextInt(5) - 2, from.y + realm.rng.nextInt(5) - 2);
        final pasture = realm.map.pasture;
        if (realm.grid.isWalkableCell(to) &&
            (pasture == null || pasture.contains(to)) &&
            realm.pathfinder.hasLineOfSight(from, to)) {
          sheep.wanderTarget = to.center;
        }
      }
      return;
    }
    if (target.x != sheep.pos.x) sheep.facingLeft = target.x < sheep.pos.x;
    sheep.pos = sheep.pos.moveTowards(target, balance.sheepSpeed * balance.secondsPerTick);
    if (sheep.pos.distanceTo(target) == 0) sheep.wanderTarget = null;
  }

  Cell? _freeCellNear(Realm realm, Cell c) {
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1)]) {
      final n = Cell(c.x + dx, c.y + dy);
      final pasture = realm.map.pasture;
      if (realm.grid.isWalkableCell(n) && (pasture == null || pasture.contains(n))) return n;
    }
    return null;
  }
}
