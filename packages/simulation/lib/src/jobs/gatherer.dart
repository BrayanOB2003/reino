import '../core/cell.dart';
import '../core/realm.dart';
import '../core/tile_pos.dart';
import '../population/pawn.dart';
import '../resources/resource_node.dart';
import 'movement.dart';

/// Distancia entre el peón y el centro del nodo cuando trabaja a un lado.
const _workOffset = 0.75;

/// Oficios de recolección (leñador, minero, pastor): busca el nodo libre más cercano de su
/// recurso, va a uno de sus lados, trabaja, carga hasta [Balance.carryCapacity] y entrega
/// en el castillo.
void updateGatherer(Realm realm, Pawn pawn) {
  final balance = realm.balance;
  final dt = balance.secondsPerTick;
  final resource = pawn.job.gathers!;
  switch (pawn.state) {
    case PawnState.idle:
      if (pawn.carrying > 0) {
        _goDeliver(realm, pawn);
        return;
      }
      _claimNode(realm, pawn);

    case PawnState.walkingToWork:
      final node = realm.nodes[pawn.nodeId!];
      if (!node.available) {
        _leaveNode(realm, pawn);
        pawn.state = PawnState.idle;
        return;
      }
      if (followPath(pawn, balance.pawnSpeed * dt)) {
        pawn.facingLeft = node.pos.x < pawn.pos.x;
        pawn.state = PawnState.working;
        pawn.workTimer = 0;
      }

    case PawnState.working:
      final node = realm.nodes[pawn.nodeId!];
      final gather = balance.gather[resource]!;
      pawn.workTimer += dt;
      if (pawn.workTimer >= gather.secondsPerUnit && node.available) {
        pawn.workTimer -= gather.secondsPerUnit;
        if (node.kind == NodeKind.sheep) node.slaughtered = true;
        node.amount--;
        pawn.cargo = resource;
        pawn.carrying++;
        realm.onNodeWorked(node);
      }
      if (pawn.carrying >= balance.carryCapacity || !node.available) {
        _leaveNode(realm, pawn);
        if (pawn.carrying > 0) {
          _goDeliver(realm, pawn);
        } else {
          pawn.state = PawnState.idle;
        }
      }

    case PawnState.carrying:
      if (followPath(pawn, balance.pawnSpeed * dt)) {
        realm.deliver(pawn.cargo!, pawn.carrying);
        pawn.carrying = 0;
        pawn.cargo = null;
        pawn.state = PawnState.idle;
      }
  }
}

/// Elige el nodo libre más cercano (en línea recta) que se pueda alcanzar y reserva un lado.
void _claimNode(Realm realm, Pawn pawn) {
  final kind = NodeKind.values.firstWhere((k) => k.resource == pawn.job.gathers);
  final candidates = realm.nodes.where((n) => n.kind == kind && n.available && n.freeSlot() != null).toList()
    ..sort((a, b) => pawn.pos.distanceTo(a.pos).compareTo(pawn.pos.distanceTo(b.pos)));

  for (final node in candidates.take(5)) {
    // Primero el lado más cercano al peón.
    final sides = pawn.pos.x <= node.pos.x ? [0, 1] : [1, 0];
    for (final slot in sides) {
      if (node.slots[slot] != null) continue;
      final spot = TilePos(node.pos.x + (slot == 0 ? -_workOffset : _workOffset), node.pos.y);
      if (!realm.grid.isWalkableCell(Cell.of(spot))) continue;
      final path = realm.pathTo(pawn.pos, spot);
      if (path == null) continue;
      node.slots[slot] = pawn.id;
      pawn
        ..nodeId = node.id
        ..slot = slot
        ..state = PawnState.walkingToWork;
      setPath(pawn, path);
      return;
    }
  }
}

void _leaveNode(Realm realm, Pawn pawn) {
  final id = pawn.nodeId;
  if (id != null) realm.nodes[id].release(pawn.id);
  pawn
    ..nodeId = null
    ..slot = null;
}

void _goDeliver(Realm realm, Pawn pawn) {
  final path = realm.pathTo(pawn.pos, realm.door.center);
  if (path == null) {
    pawn.state = PawnState.idle; // atrapado: lo intentará en el siguiente paso
    return;
  }
  setPath(pawn, path);
  pawn.state = PawnState.carrying;
}
