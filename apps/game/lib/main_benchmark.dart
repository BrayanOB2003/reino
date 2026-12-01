import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:simulation/simulation.dart';

import 'main.dart';
import 'reino_game.dart';

/// Fase 0: prueba de rendimiento. N peones caminan con A* a destinos al azar por el mapa
/// de prueba. Ejecutar en el móvil en modo release:
///   flutter run -t lib/main_benchmark.dart --release --dart-define=PAWNS=100
const pawnCount = int.fromEnvironment('PAWNS', defaultValue: 100);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final balance = await loadBalance();
  final game = ReinoGame(balance: balance, mapFile: 'test_island.tmx', jobs: const {Job.wanderer: pawnCount});
  runApp(ReinoApp(
    game: game,
    extraOverlays: {'stats': (context, game) => BenchmarkStats(game: game)},
  ));
}

/// Muestra FPS (medidos por Flutter, fotograma a fotograma) y el coste del pathfinding.
class BenchmarkStats extends StatefulWidget {
  const BenchmarkStats({super.key, required this.game});

  final ReinoGame game;

  @override
  State<BenchmarkStats> createState() => _BenchmarkStatsState();
}

class _BenchmarkStatsState extends State<BenchmarkStats> {
  final List<double> _frameMs = [];
  Timer? _timer;
  String _text = 'midiendo…';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _report());
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _frameMs.add(t.totalSpan.inMicroseconds / 1000);
    }
  }

  void _report() {
    if (_frameMs.isEmpty || !widget.game.isLoaded) return;
    final sorted = [..._frameMs]..sort();
    final avg = sorted.reduce((a, b) => a + b) / sorted.length;
    final p95 = sorted[(sorted.length * 0.95).floor().clamp(0, sorted.length - 1)];
    final s = widget.game.sim.pathStats;
    final pathAvg = s.requests == 0 ? 0 : s.microseconds / s.requests;
    setState(() {
      _text = '${widget.game.sim.pawns.length} peones · ${_frameMs.length} fps\n'
          'fotograma: ${avg.toStringAsFixed(1)} ms medio · ${p95.toStringAsFixed(1)} ms p95\n'
          'A*: ${s.requests} caminos/s · ${pathAvg.toStringAsFixed(0)} µs cada uno';
    });
    _frameMs.clear();
    s.reset();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(10),
          color: const Color(0xCC000000),
          child: Text(_text, style: const TextStyle(color: Colors.white, fontSize: 14, fontFamily: 'monospace')),
        ),
      ),
    );
  }
}
