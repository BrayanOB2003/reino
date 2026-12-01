/// Simulación del juego en Dart puro: economía, producción, transporte, población y ascensos.
///
/// No depende de Flutter ni de Flame. El juego la avanza con pasos fijos ([Realm.tick])
/// y dibuja su estado. Cada carpeta de `src/` es un módulo (ver `docs/plan.md`).
library;

export 'src/core/balance.dart';
export 'src/core/realm.dart';
export 'src/core/tile_pos.dart';
export 'src/population/pawn.dart';
export 'src/resources/resource.dart';
export 'src/resources/tree.dart';
