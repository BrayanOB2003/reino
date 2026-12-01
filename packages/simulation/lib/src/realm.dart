import 'dart:math' as math;

import 'balance.dart';

/// Recursos del juego.
enum Resource { wood, gold, meat }

/// Posición en el mapa, en tiles (puede tener decimales mientras una unidad camina).
class TilePos {
  const TilePos(this.x, this.y);

  final double x;
  final double y;

  double distanceTo(TilePos other) => math.sqrt(math.pow(other.x - x, 2) + math.pow(other.y - y, 2));

  /// Avanza hacia [target] como mucho [step] tiles.
  TilePos moveTowards(TilePos target, double step) {
    final d = distanceTo(target);
    if (d <= step || d == 0) return target;
    return TilePos(x + (target.x - x) / d * step, y + (target.y - y) / d * step);
  }

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}

class Tree {
  Tree({required this.id, required this.pos, required this.wood});

  final int id;
  final TilePos pos;
  int wood;

  bool get isStump => wood <= 0;
}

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

/// El estado completo de la partida. No sabe nada de Flutter ni de Flame.
///
/// Por ahora solo hay leñadores: van al árbol más cercano con madera, talan,
/// cargan hasta [Balance.carryCapacity] y entregan en el castillo.
class Realm {
  Realm({required this.balance, required this.castle, required List<TilePos> trees, int pawns = 0})
      : trees = [for (var i = 0; i < trees.length; i++) Tree(id: i, pos: trees[i], wood: balance.woodPerTree)] {
    for (var i = 0; i < pawns; i++) {
      this.pawns.add(Pawn(id: i, pos: castle));
    }
  }

  final Balance balance;

  /// Punto de entrega de recursos.
  final TilePos castle;
  final List<Tree> trees;
  final List<Pawn> pawns = [];
  final Map<Resource, int> stock = {for (final r in Resource.values) r: 0};

  int tickCount = 0;

  double get elapsedSeconds => tickCount * balance.secondsPerTick;

  /// Avanza la simulación un paso fijo.
  void tick() {
    for (final pawn in pawns) {
      _updateWoodcutter(pawn);
    }
    tickCount++;
  }

  /// Avanza [seconds] segundos de simulación (útil en tests).
  void advance(double seconds) {
    final ticks = (seconds * balance.ticksPerSecond).round();
    for (var i = 0; i < ticks; i++) {
      tick();
    }
  }

  void _updateWoodcutter(Pawn pawn) {
    final dt = balance.secondsPerTick;
    final step = balance.pawnSpeed * dt;
    switch (pawn.state) {
      case PawnState.idle:
        final tree = _nearestTreeWithWood(pawn.pos);
        if (tree != null) {
          pawn.treeId = tree.id;
          pawn.state = PawnState.walkingToWork;
        }
      case PawnState.walkingToWork:
        final tree = trees[pawn.treeId!];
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
        final tree = trees[pawn.treeId!];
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
        _walk(pawn, castle, step);
        if (pawn.pos.distanceTo(castle) == 0) {
          stock[Resource.wood] = stock[Resource.wood]! + pawn.carrying;
          pawn.carrying = 0;
          pawn.state = PawnState.idle;
        }
    }
  }

  void _walk(Pawn pawn, TilePos target, double step) {
    if (target.x != pawn.pos.x) pawn.facingLeft = target.x < pawn.pos.x;
    pawn.pos = pawn.pos.moveTowards(target, step);
  }

  Tree? _nearestTreeWithWood(TilePos from) {
    Tree? best;
    for (final tree in trees) {
      if (tree.isStump) continue;
      if (best == null || from.distanceTo(tree.pos) < from.distanceTo(best.pos)) best = tree;
    }
    return best;
  }
}
