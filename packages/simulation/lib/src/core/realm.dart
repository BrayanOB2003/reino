import '../jobs/woodcutter.dart';
import '../population/pawn.dart';
import '../resources/resource.dart';
import '../resources/tree.dart';
import 'balance.dart';
import 'tile_pos.dart';

/// El estado completo de la partida. No sabe nada de Flutter ni de Flame.
///
/// Avanza con pasos fijos ([tick]) y en cada paso ejecuta los sistemas de cada módulo.
/// Por ahora solo hay leñadores (módulo `jobs/`).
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
      updateWoodcutter(this, pawn);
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
}
