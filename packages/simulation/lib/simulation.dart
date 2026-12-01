/// Simulación del juego en Dart puro: economía, producción, transporte, población y ascensos.
///
/// No depende de Flutter ni de Flame. El juego la avanza con pasos fijos ([Realm.tick])
/// y dibuja su estado. Cada carpeta de `src/` es un módulo (ver `docs/plan.md`).
library;

export 'src/construction/building.dart';
export 'src/core/balance.dart';
export 'src/core/cell.dart';
export 'src/core/command.dart';
export 'src/core/realm.dart';
export 'src/core/rng.dart';
export 'src/core/summary.dart';
export 'src/core/tile_pos.dart';
export 'src/jobs/job.dart';
export 'src/map/game_map.dart';
export 'src/map/tile_grid.dart';
export 'src/pathfinding/astar.dart';
export 'src/population/pawn.dart';
export 'src/resources/resource.dart';
export 'src/resources/resource_node.dart';
