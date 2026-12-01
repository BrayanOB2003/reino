import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simulation/simulation.dart';

import 'reino_game.dart';
import 'state/providers.dart';
import 'ui/game_screen.dart';

/// Partida nueva en el mapa de prueba: el jugador reparte oficios y construye casas (fase 2).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final balance = await loadBalance();
  runApp(ReinoApp(game: ReinoGame(balance: balance, mapFile: 'test_island.tmx')));
}

Future<Balance> loadBalance() async {
  final text = await rootBundle.loadString('assets/data/balance.json');
  return Balance.fromJson(jsonDecode(text) as Map<String, dynamic>);
}

class ReinoApp extends StatelessWidget {
  const ReinoApp({super.key, required this.game, this.showManagement = true, this.extraOverlay});

  final ReinoGame game;
  final bool showManagement;
  final Widget? extraOverlay;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [gameProvider.overrideWithValue(game)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF6B4A2B), useMaterial3: true),
        home: GameScreen(showManagement: showManagement, extraOverlay: extraOverlay),
      ),
    );
  }
}
