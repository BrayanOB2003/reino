import '../jobs/gatherer.dart';
import '../jobs/job.dart';
import '../jobs/wanderer.dart';
import '../map/game_map.dart';
import '../map/tile_grid.dart';
import '../pathfinding/astar.dart';
import '../population/pawn.dart';
import '../resources/nature.dart';
import '../resources/resource.dart';
import '../resources/resource_node.dart';
import 'balance.dart';
import 'cell.dart';
import 'rng.dart';
import 'tile_pos.dart';

/// Estadísticas del pathfinding (para la prueba de rendimiento).
class PathStats {
  int requests = 0;
  int expanded = 0;
  int microseconds = 0;

  void reset() => requests = expanded = microseconds = 0;
}

/// El estado completo de la partida. No sabe nada de Flutter ni de Flame.
///
/// Avanza con pasos fijos ([tick]); en cada paso ejecuta los sistemas de cada módulo:
/// naturaleza (`resources/`) y oficios (`jobs/`).
class Realm {
  Realm({required this.balance, required this.map, Map<Job, int> jobs = const {}, int seed = 1})
      : rng = Rng(seed),
        pathfinder = AStar(map.grid),
        door = map.castleDoor {
    for (final e in map.entities) {
      final kind = switch (e.kind) {
        EntityKind.tree => NodeKind.tree,
        EntityKind.gold => NodeKind.gold,
        EntityKind.sheep => NodeKind.sheep,
        _ => null,
      };
      if (kind != null) _addNode(kind, e.cell.center);
    }
    for (final entry in jobs.entries) {
      addPawns(entry.value, entry.key);
    }
  }

  final Balance balance;
  final GameMap map;
  final Rng rng;
  final AStar pathfinder;

  /// Punto de entrega: la puerta del castillo.
  final Cell door;

  final List<ResourceNode> nodes = [];
  final List<Pawn> pawns = [];
  final Map<Resource, int> stock = {for (final r in Resource.values) r: 0};
  final PathStats pathStats = PathStats();
  final Nature _nature = Nature();

  int tickCount = 0;
  List<Cell>? _walkable;

  TileGrid get grid => map.grid;
  double get elapsedSeconds => tickCount * balance.secondsPerTick;

  /// Celdas transitables (se calculan una vez; para destinos al azar).
  List<Cell> get walkableCells => _walkable ??= grid.walkableCells();

  /// Crea [count] peones en la puerta del castillo con el oficio [job].
  void addPawns(int count, Job job) {
    for (var i = 0; i < count; i++) {
      pawns.add(Pawn(id: pawns.length, pos: door.center, job: job));
    }
  }

  ResourceNode _addNode(NodeKind kind, TilePos pos) {
    final node = ResourceNode(id: nodes.length, kind: kind, pos: pos, maxAmount: balance.gather[kind.resource]!.amountPerNode);
    nodes.add(node);
    return node;
  }

  ResourceNode spawnSheep(TilePos pos) => _addNode(NodeKind.sheep, pos);

  /// Avanza la simulación un paso fijo.
  void tick() {
    _nature.update(this);
    for (final pawn in pawns) {
      switch (pawn.job) {
        case Job.woodcutter || Job.miner || Job.shepherd:
          updateGatherer(this, pawn);
        case Job.wanderer:
          updateWanderer(this, pawn);
        case Job.none:
          break;
      }
    }
    tickCount++;
  }

  /// Avanza [seconds] segundos de simulación (útil en tests y bots).
  void advance(double seconds) {
    final ticks = (seconds * balance.ticksPerSecond).round();
    for (var i = 0; i < ticks; i++) {
      tick();
    }
  }

  /// Suma recursos al almacén.
  void deliver(Resource resource, int amount) => stock[resource] = stock[resource]! + amount;

  /// Llamado cada vez que se saca una unidad de un nodo.
  void onNodeWorked(ResourceNode node) {
    if (!node.isEmpty) return;
    switch (node.kind) {
      case NodeKind.gold:
        // El oro se acaba: la piedra desaparece y su celda queda libre.
        node.removed = true;
        grid.setWalkable(node.pos.x.floor(), node.pos.y.floor(), true);
        _walkable = null;
      case NodeKind.sheep:
        node.removed = true;
      case NodeKind.tree:
        break; // queda como tocón (sigue bloqueando) y vuelve a crecer
    }
  }

  /// Camino de [from] a [to] en puntos (tiles), suavizado. `null` si no se puede llegar.
  List<TilePos>? pathTo(TilePos from, TilePos to) {
    final watch = Stopwatch()..start();
    var start = Cell.of(from);
    if (!grid.isWalkableCell(start)) start = _nearestWalkable(start) ?? start;
    final cells = pathfinder.findPath(start, Cell.of(to));
    pathStats.requests += 1;
    pathStats.expanded += pathfinder.lastExpanded;
    pathStats.microseconds += watch.elapsedMicroseconds;
    if (cells == null) return null;
    final smooth = pathfinder.smooth(cells);
    return [for (var i = 1; i < smooth.length - 1; i++) smooth[i].center, to];
  }

  Cell? _nearestWalkable(Cell c) {
    for (var r = 1; r <= 2; r++) {
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          if (grid.isWalkable(c.x + dx, c.y + dy)) return Cell(c.x + dx, c.y + dy);
        }
      }
    }
    return null;
  }
}
