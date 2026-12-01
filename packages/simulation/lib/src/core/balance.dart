/// Números de equilibrio. Nunca se fijan en el código: se cargan de `balance.json`.
///
/// Las distancias van en tiles (64 px) y los tiempos en segundos.
class Balance {
  const Balance({
    required this.ticksPerSecond,
    required this.pawnSpeed,
    required this.carryCapacity,
    required this.chopSecondsPerUnit,
    required this.woodPerTree,
  });

  /// Pasos de simulación por segundo (fijos, para que sea determinista).
  final int ticksPerSecond;

  /// Velocidad de un peón, en tiles por segundo.
  final double pawnSpeed;

  /// Unidades que carga un peón por viaje.
  final int carryCapacity;

  /// Segundos de trabajo para sacar una unidad de madera.
  final double chopSecondsPerUnit;

  /// Madera que tiene un árbol antes de quedar como tocón.
  final int woodPerTree;

  double get secondsPerTick => 1 / ticksPerSecond;

  factory Balance.fromJson(Map<String, dynamic> json) => Balance(
        ticksPerSecond: json['ticksPerSecond'] as int,
        pawnSpeed: (json['pawnSpeed'] as num).toDouble(),
        carryCapacity: json['carryCapacity'] as int,
        chopSecondsPerUnit: (json['chopSecondsPerUnit'] as num).toDouble(),
        woodPerTree: json['woodPerTree'] as int,
      );

  Map<String, dynamic> toJson() => {
        'ticksPerSecond': ticksPerSecond,
        'pawnSpeed': pawnSpeed,
        'carryCapacity': carryCapacity,
        'chopSecondsPerUnit': chopSecondsPerUnit,
        'woodPerTree': woodPerTree,
      };
}
