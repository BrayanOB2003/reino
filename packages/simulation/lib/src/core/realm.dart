import '../construction/building.dart';
import '../jobs/builder.dart';
import '../jobs/gatherer.dart';
import '../jobs/job.dart';
import '../jobs/movement.dart';
import '../jobs/wanderer.dart';
import '../map/game_map.dart';
import '../map/tile_grid.dart';
import '../pathfinding/astar.dart';
import '../population/pawn.dart';
import '../population/population.dart';
import '../resources/nature.dart';
import '../resources/resource.dart';
import '../resources/resource_node.dart';
import 'balance.dart';
import 'cell.dart';
import 'command.dart';
import 'rng.dart';
import 'summary.dart';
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
/// Avanza con pasos fijos ([tick]). En cada paso: aplica las órdenes del jugador
/// ([issue]), reparte oficios, y ejecuta naturaleza (`resources/`), población
/// (`population/`) y oficios (`jobs/`).
class Realm {
  /// Realm con los peones indicados en [jobs] y sin recursos (tests, bots y pruebas).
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
      if (Job.assignable.contains(entry.key)) jobTargets[entry.key] = entry.value;
    }
  }

  /// Partida nueva: los peones y recursos iniciales de [Balance], todos sin oficio.
  factory Realm.newGame({required Balance balance, required GameMap map, int seed = 1}) {
    final realm = Realm(balance: balance, map: map, jobs: {Job.none: balance.startingPawns}, seed: seed);
    for (final e in balance.startingStock.entries) {
      realm.stock[e.key] = e.value;
    }
    return realm;
  }

  final Balance balance;
  final GameMap map;
  final Rng rng;
  final AStar pathfinder;

  /// Punto de entrega: la puerta del castillo.
  final Cell door;

  final List<ResourceNode> nodes = [];
  final List<Pawn> pawns = [];
  final List<Building> buildings = [];
  final Map<Resource, int> stock = {for (final r in Resource.values) r: 0};

  /// Cuántos peones quiere el jugador en cada oficio de recolección.
  final Map<Job, int> jobTargets = {for (final j in Job.assignable) j: 0};

  final PathStats pathStats = PathStats();
  final Nature _nature = Nature();
  final Population population = Population();
  final List<Command> _pending = [];

  int tickCount = 0;

  /// Sube cada vez que cambian las celdas transitables (los caminos viejos se recalculan).
  int gridVersion = 0;
  List<Cell>? _walkable;

  TileGrid get grid => map.grid;
  double get elapsedSeconds => tickCount * balance.secondsPerTick;

  /// Celdas transitables (se recalculan cuando cambia el mapa; para destinos al azar).
  List<Cell> get walkableCells => _walkable ??= grid.walkableCells();

  /// Hueco de población: el castillo más las casas terminadas.
  int get populationCap =>
      balance.castlePopulation +
      buildings.where((b) => b.done).fold(0, (sum, b) => sum + (balance.buildings[b.kind]?.population ?? 0));

  // ---------- órdenes ----------

  /// Encola una orden del jugador; se aplica al empezar el siguiente tick.
  void issue(Command command) => _pending.add(command);

  void _apply(Command command) {
    switch (command) {
      case SetJobTarget(:final job, :final count):
        if (Job.assignable.contains(job)) jobTargets[job] = count < 0 ? 0 : count;
      case PlaceBuilding(:final kind, :final cell):
        if (canPlace(kind, cell) == Placement.ok) _placeBuilding(kind, cell);
    }
  }

  /// ¿Se puede colocar [kind] con su esquina superior izquierda en [cell]?
  Placement canPlace(BuildingKind kind, Cell cell) {
    final data = balance.buildings[kind];
    if (data == null) return Placement.unknownBuilding;
    for (var dy = 0; dy < data.height; dy++) {
      for (var dx = 0; dx < data.width; dx++) {
        final c = Cell(cell.x + dx, cell.y + dy);
        if (!grid.isWalkableCell(c) || c == door) return Placement.blocked;
      }
    }
    // Delante de la obra tiene que quedar sitio para trabajar.
    final probe = Building(id: -1, kind: kind, cell: cell, width: data.width, height: data.height);
    if (!probe.workSpots.any(grid.isWalkableCell)) return Placement.blocked;
    for (final e in data.cost.entries) {
      if (stock[e.key]! < e.value) return Placement.tooExpensive;
    }
    return Placement.ok;
  }

  void _placeBuilding(BuildingKind kind, Cell cell) {
    final data = balance.buildings[kind]!;
    for (final e in data.cost.entries) {
      stock[e.key] = stock[e.key]! - e.value;
    }
    buildings.add(Building(id: buildings.length, kind: kind, cell: cell, width: data.width, height: data.height));
    for (var dy = 0; dy < data.height; dy++) {
      for (var dx = 0; dx < data.width; dx++) {
        grid.setWalkable(cell.x + dx, cell.y + dy, false);
      }
    }
    _mapChanged();
  }

  /// Llamado por un constructor al terminar la obra.
  void completeBuilding(Building site) {
    site.done = true;
    for (final pawn in pawns) {
      if (pawn.buildingId == site.id) {
        leaveSite(this, pawn);
        if (pawn.state != PawnState.carrying) pawn.state = PawnState.idle;
      }
    }
  }

  void _mapChanged() {
    gridVersion++;
    _walkable = null;
  }

  // ---------- reparto de oficios ----------

  /// Ajusta los oficios a [jobTargets]: los que sobran pasan a constructores; los que
  /// faltan salen de los constructores (primero los que no están en una obra).
  void _balanceJobs() {
    for (final job in Job.assignable) {
      final current = pawns.where((p) => p.job == job).toList();
      final target = jobTargets[job]!;
      if (current.length > target) {
        // Primero los que están parados o caminando; los que llevan carga la entregan igual.
        current.sort((a, b) => _busyness(a).compareTo(_busyness(b)));
        for (final pawn in current.take(current.length - target)) {
          _changeJob(pawn, Job.none);
        }
      } else if (current.length < target) {
        final free = pawns.where((p) => p.job == Job.none).toList()
          ..sort((a, b) => _busyness(a).compareTo(_busyness(b)));
        for (final pawn in free.take(target - current.length)) {
          _changeJob(pawn, job);
        }
      }
    }
  }

  int _busyness(Pawn p) => switch (p.state) {
        PawnState.idle => 0,
        PawnState.walkingToWork => 1,
        PawnState.working => 2,
        PawnState.carrying => 3,
      };

  void _changeJob(Pawn pawn, Job job) {
    leaveNode(this, pawn);
    leaveSite(this, pawn);
    pawn.job = job;
    pawn.workTimer = 0;
    // Si llevaba algo, lo entrega antes de empezar el nuevo oficio.
    if (pawn.carrying > 0) {
      goDeliver(this, pawn);
    } else {
      pawn
        ..state = PawnState.idle
        ..path = const []
        ..pathIndex = 0;
    }
  }

  // ---------- paso de simulación ----------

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
    for (final command in _pending) {
      _apply(command);
    }
    _pending.clear();
    _balanceJobs();

    _nature.update(this);
    population.update(this);
    for (final pawn in pawns) {
      if (!refreshPath(this, pawn)) {
        // El mapa cambió y ya no puede llegar: suelta lo que hacía y vuelve a decidir.
        leaveNode(this, pawn);
        leaveSite(this, pawn);
        pawn.state = PawnState.idle;
      }
      switch (pawn.job) {
        case Job.woodcutter || Job.miner || Job.shepherd:
          updateGatherer(this, pawn);
        case Job.wanderer:
          updateWanderer(this, pawn);
        case Job.none:
          updateBuilder(this, pawn);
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
        _mapChanged();
      case NodeKind.sheep:
        node.removed = true;
      case NodeKind.tree:
        break; // queda como tocón (sigue bloqueando) y vuelve a crecer
    }
  }

  /// Resumen para la interfaz.
  RealmSummary summary() {
    final counts = <Job, int>{for (final j in [Job.none, ...Job.assignable]) j: 0};
    for (final p in pawns) {
      counts[p.job] = (counts[p.job] ?? 0) + 1;
    }
    return RealmSummary(
      stock: Map.of(stock),
      population: pawns.length,
      populationCap: populationCap,
      jobCounts: counts,
      jobTargets: Map.of(jobTargets),
      sitesPending: buildings.where((b) => !b.done).length,
    );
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
