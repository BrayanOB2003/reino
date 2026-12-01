import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:simulation/simulation.dart';

import 'reino_game.dart';
import 'ui/resource_bar.dart';

/// Fase 1: recolección de madera, oro y carne en el mapa de prueba.
/// El reparto de oficios es fijo hasta la fase 2 (panel de oficios con +/−).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final balance = await loadBalance();
  runApp(ReinoApp(
    game: ReinoGame(
      balance: balance,
      mapFile: 'test_island.tmx',
      jobs: const {Job.woodcutter: 4, Job.miner: 2, Job.shepherd: 2},
    ),
  ));
}

Future<Balance> loadBalance() async {
  final text = await rootBundle.loadString('assets/data/balance.json');
  return Balance.fromJson(jsonDecode(text) as Map<String, dynamic>);
}

class ReinoApp extends StatelessWidget {
  const ReinoApp({super.key, required this.game, this.extraOverlays = const {}});

  final ReinoGame game;
  final Map<String, Widget Function(BuildContext, ReinoGame)> extraOverlays;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: GameWidget(
          game: game,
          overlayBuilderMap: {'hud': (context, ReinoGame game) => ResourceBar(game: game), ...extraOverlays},
          initialActiveOverlays: ['hud', ...extraOverlays.keys],
        ),
      ),
    );
  }
}
