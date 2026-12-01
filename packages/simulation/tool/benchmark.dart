// Prueba de rendimiento de la simulación (fase 0), sin gráficos.
//   dart run tool/benchmark.dart [peones] [segundos]
import 'dart:convert';
import 'dart:io';

import 'package:simulation/simulation.dart';

void main(List<String> args) {
  final pawns = args.isNotEmpty ? int.parse(args[0]) : 100;
  final seconds = args.length > 1 ? double.parse(args[1]) : 120;
  final balance = Balance.fromJson(
      jsonDecode(File('../../apps/game/assets/data/balance.json').readAsStringSync()) as Map<String, dynamic>);
  final map = GameMap.fromTmx(File('../../apps/game/assets/tiles/test_island.tmx').readAsStringSync());
  final realm = Realm(balance: balance, map: map, jobs: {Job.wanderer: pawns}, seed: 1);

  final ticks = (seconds * balance.ticksPerSecond).round();
  final watch = Stopwatch()..start();
  var worst = 0;
  for (var i = 0; i < ticks; i++) {
    final t = watch.elapsedMicroseconds;
    realm.tick();
    final dt = watch.elapsedMicroseconds - t;
    if (dt > worst) worst = dt;
  }
  final total = watch.elapsedMicroseconds;
  final s = realm.pathStats;
  print('$pawns peones, ${seconds.toStringAsFixed(0)} s simulados ($ticks ticks)');
  print('tick medio: ${(total / ticks).toStringAsFixed(1)} µs · peor tick: $worst µs');
  print('caminos: ${s.requests} · ${(s.microseconds / s.requests).toStringAsFixed(1)} µs y '
      '${(s.expanded / s.requests).toStringAsFixed(0)} celdas expandidas de media');
  print('presupuesto por fotograma a 60 FPS: 16 667 µs');
}
