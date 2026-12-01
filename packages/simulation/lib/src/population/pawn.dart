import '../core/tile_pos.dart';
import '../jobs/job.dart';
import '../resources/resource.dart';

/// Qué está haciendo un peón. El dibujo elige la animación a partir de esto y del oficio.
enum PawnState {
  /// Esperando o decidiendo qué hacer.
  idle,

  /// Caminando hacia su trabajo (o a un destino cualquiera, en la prueba de rendimiento).
  walkingToWork,

  /// Trabajando en un nodo (talar, picar, cuchillo).
  working,

  /// Llevando la carga al punto de entrega.
  carrying,
}

class Pawn {
  Pawn({required this.id, required this.pos, this.job = Job.none});

  final int id;
  TilePos pos;
  Job job;

  /// Hacia dónde mira: true = izquierda (el sprite se voltea).
  bool facingLeft = false;

  PawnState state = PawnState.idle;

  /// Qué lleva encima y cuánto.
  Resource? cargo;
  int carrying = 0;

  /// Nodo en el que trabaja (o hacia el que va) y en qué lado.
  int? nodeId;
  int? slot;

  /// Camino que está siguiendo (puntos en tiles) y por cuál va.
  List<TilePos> path = const [];
  int pathIndex = 0;

  /// Versión del mapa con la que se calculó el camino (si cambia, se recalcula).
  int pathVersion = 0;

  /// Obra en la que construye (o hacia la que va), si no tiene oficio.
  int? buildingId;

  /// Segundos acumulados en el trabajo actual.
  double workTimer = 0;

  bool get hasPath => pathIndex < path.length;
}
