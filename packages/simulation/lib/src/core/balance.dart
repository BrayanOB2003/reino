import '../resources/resource.dart';

/// Ritmo de recolección de un recurso.
class GatherBalance {
  const GatherBalance({required this.secondsPerUnit, required this.amountPerNode});

  /// Segundos de trabajo para sacar una unidad.
  final double secondsPerUnit;

  /// Cuánto tiene un nodo (árbol, piedra de oro, oveja) al aparecer.
  final int amountPerNode;

  factory GatherBalance.fromJson(Map<String, dynamic> json) => GatherBalance(
        secondsPerUnit: (json['secondsPerUnit'] as num).toDouble(),
        amountPerNode: json['amountPerNode'] as int,
      );

  Map<String, dynamic> toJson() => {'secondsPerUnit': secondsPerUnit, 'amountPerNode': amountPerNode};
}

/// Números de equilibrio. Nunca se fijan en el código: se cargan de `balance.json`.
///
/// Las distancias van en tiles (64 px) y los tiempos en segundos.
class Balance {
  const Balance({
    required this.ticksPerSecond,
    required this.pawnSpeed,
    required this.carryCapacity,
    required this.gather,
    required this.treeRegrowSeconds,
    required this.sheepBreedSeconds,
    required this.sheepMax,
    required this.sheepSpeed,
  });

  /// Pasos de simulación por segundo (fijos, para que sea determinista).
  final int ticksPerSecond;

  /// Velocidad de un peón, en tiles por segundo.
  final double pawnSpeed;

  /// Unidades que carga un peón por viaje.
  final int carryCapacity;

  /// Ritmo de recolección por recurso.
  final Map<Resource, GatherBalance> gather;

  /// Segundos que tarda un tocón en volver a ser árbol.
  final double treeRegrowSeconds;

  /// Cada cuántos segundos nace una oveja (si quedan al menos 2).
  final double sheepBreedSeconds;

  /// Máximo de ovejas vivas en el mapa.
  final int sheepMax;

  /// Velocidad de las ovejas al pastar, en tiles por segundo.
  final double sheepSpeed;

  double get secondsPerTick => 1 / ticksPerSecond;

  factory Balance.fromJson(Map<String, dynamic> json) => Balance(
        ticksPerSecond: json['ticksPerSecond'] as int,
        pawnSpeed: (json['pawnSpeed'] as num).toDouble(),
        carryCapacity: json['carryCapacity'] as int,
        gather: {
          for (final entry in (json['gather'] as Map<String, dynamic>).entries)
            Resource.values.byName(entry.key): GatherBalance.fromJson(entry.value as Map<String, dynamic>),
        },
        treeRegrowSeconds: (json['treeRegrowSeconds'] as num).toDouble(),
        sheepBreedSeconds: (json['sheepBreedSeconds'] as num).toDouble(),
        sheepMax: json['sheepMax'] as int,
        sheepSpeed: (json['sheepSpeed'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'ticksPerSecond': ticksPerSecond,
        'pawnSpeed': pawnSpeed,
        'carryCapacity': carryCapacity,
        'gather': {for (final e in gather.entries) e.key.name: e.value.toJson()},
        'treeRegrowSeconds': treeRegrowSeconds,
        'sheepBreedSeconds': sheepBreedSeconds,
        'sheepMax': sheepMax,
        'sheepSpeed': sheepSpeed,
      };
}
