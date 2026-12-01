import 'dart:convert';
import 'dart:io';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/components/pawn_component.dart';
import 'package:game/main.dart';
import 'package:game/reino_game.dart';
import 'package:simulation/simulation.dart';

/// Prueba de extremo a extremo de la fase 2: carga el juego real (mapa, sprites) y usa la
/// interfaz como lo haría el jugador.
void main() {
  late Balance balance;

  setUpAll(() {
    balance = Balance.fromJson(jsonDecode(File('assets/data/balance.json').readAsStringSync()) as Map<String, dynamic>);
  });

  Future<ReinoGame> startGame(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    final game = ReinoGame(balance: balance, mapFile: 'test_island.tmx');
    await tester.runAsync(() async {
      await tester.pumpWidget(ReinoApp(game: game));
      // Carga real de imágenes y del mapa: hay que dejar correr el tiempo de verdad.
      for (var i = 0; i < 100 && !game.isLoaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    expect(game.isLoaded, isTrue, reason: 'el juego no terminó de cargar');
    await tester.pump();
    return game;
  }

  /// Avanza el juego [seconds] segundos (la simulación va por pasos fijos dentro de update).
  Future<void> play(WidgetTester tester, ReinoGame game, double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      game.update(0.1);
    }
    await tester.pump();
  }

  testWidgets('partida nueva: barra de recursos y población iniciales', (tester) async {
    final game = await startGame(tester);
    expect(game.sim.pawns, hasLength(balance.startingPawns));
    expect(find.text('${balance.startingStock[Resource.wood]}'), findsWidgets);
    expect(find.text('${balance.startingPawns}/${balance.castlePopulation}'), findsOneWidget);
    expect(find.text('Leñadores'), findsOneWidget);
    expect(find.text('Casa'), findsOneWidget);

    // El mundo tiene los peones dibujados y la cámara empieza mirando la puerta del castillo.
    await play(tester, game, 0.1);
    expect(game.world.children.whereType<PawnComponent>(), hasLength(balance.startingPawns));
    final door = toPixels(game.sim.door.center);
    expect(game.camera.viewfinder.position.distanceTo(door), lessThan(tileSize * 6));
  });

  testWidgets('el botón + de leñadores asigna un peón libre', (tester) async {
    final game = await startGame(tester);
    final plus = find.descendant(of: find.ancestor(of: find.text('Leñadores'), matching: find.byType(Row)).first, matching: find.byIcon(Icons.add));
    await tester.tap(plus);
    await play(tester, game, 0.2);
    expect(game.sim.jobTargets[Job.woodcutter], 1);
    expect(game.sim.pawns.where((p) => p.job == Job.woodcutter), hasLength(1));
  });

  testWidgets('colocar una casa: se cobra, se construye y sube la población máxima', (tester) async {
    final game = await startGame(tester);
    await tester.tap(find.text('Casa'));
    await tester.pump();
    expect(find.text('Construir aquí'), findsOneWidget);

    // Mueve la cámara a un sitio libre cerca del castillo (como al arrastrar el mapa) y
    // espera a que la vista previa diga que el sitio es válido.
    game.camera.viewfinder.position = Vector2(24 * tileSize, 15 * tileSize);
    final confirm = find.widgetWithText(FilledButton, 'Construir aquí');
    for (var i = 0; i < 50 && tester.widget<FilledButton>(confirm).onPressed == null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await play(tester, game, 0.1);
    }
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull, reason: 'el sitio debería ser válido');
    await tester.tap(confirm);
    await play(tester, game, 0.2);

    expect(game.sim.buildings, hasLength(1));
    expect(game.sim.stock[Resource.wood], balance.startingStock[Resource.wood]! - 10);
    expect(find.text('Construir aquí'), findsNothing, reason: 'sale del modo construcción');

    await play(tester, game, 40);
    expect(game.sim.buildings.single.done, isTrue);
    expect(game.sim.populationCap, balance.castlePopulation + 4);
  });
}
