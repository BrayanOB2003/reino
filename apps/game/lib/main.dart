import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:simulation/simulation.dart';

import 'reino_game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final balanceJson = await rootBundle.loadString('assets/data/balance.json');
  final balance = Balance.fromJson(jsonDecode(balanceJson) as Map<String, dynamic>);
  runApp(ReinoApp(game: ReinoGame(balance: balance)));
}

class ReinoApp extends StatelessWidget {
  const ReinoApp({super.key, required this.game});

  final ReinoGame game;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: GameWidget(
          game: game,
          overlayBuilderMap: {'hud': (context, ReinoGame game) => ResourceBar(game: game)},
          initialActiveOverlays: const ['hud'],
        ),
      ),
    );
  }
}

/// Barra de recursos (widgets de Flutter sobre el juego).
///
/// Usa un ValueNotifier provisional; la decisión Riverpod vs Bloc está pendiente.
class ResourceBar extends StatelessWidget {
  const ResourceBar({super.key, required this.game});

  final ReinoGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xCC2B2118), borderRadius: BorderRadius.circular(8)),
          child: ValueListenableBuilder<Map<Resource, int>>(
            valueListenable: game.stock,
            builder: (context, stock, _) => Text(
              'Madera: ${stock[Resource.wood]}   Oro: ${stock[Resource.gold]}   Carne: ${stock[Resource.meat]}',
              style: const TextStyle(color: Color(0xFFFFF8EA), fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
