import '../resources/resource.dart';

/// Oficios de los peones.
enum Job {
  /// Sin oficio asignado: construye las obras pendientes (o espera).
  none(null),
  woodcutter(Resource.wood),
  miner(Resource.gold),
  shepherd(Resource.meat),

  /// Solo para la prueba de rendimiento (fase 0): camina a destinos al azar.
  wanderer(null);

  const Job(this.gathers);

  /// Recurso que recolecta, si es un oficio de recolección.
  final Resource? gathers;

  /// Oficios que el jugador reparte con +/−.
  static const assignable = [woodcutter, miner, shepherd];
}
