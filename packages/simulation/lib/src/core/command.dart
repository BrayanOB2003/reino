import '../construction/building.dart';
import '../jobs/job.dart';
import 'cell.dart';

/// Órdenes del jugador. El juego nunca cambia el estado de la simulación directamente:
/// envía órdenes con [Realm.issue] y se aplican al empezar el siguiente tick. Así el
/// guardado, las repeticiones y los bots usan el mismo camino.
sealed class Command {
  const Command();
}

/// Cuántos peones quiere el jugador en un oficio de recolección.
/// Los peones que no tienen oficio construyen.
class SetJobTarget extends Command {
  const SetJobTarget(this.job, this.count);

  final Job job;
  final int count;
}

/// Colocar un edificio con su esquina superior izquierda en [cell]. Se paga al colocarlo.
class PlaceBuilding extends Command {
  const PlaceBuilding(this.kind, this.cell);

  final BuildingKind kind;
  final Cell cell;
}

/// Por qué se puede o no colocar un edificio en un sitio.
enum Placement { ok, blocked, tooExpensive, unknownBuilding }
