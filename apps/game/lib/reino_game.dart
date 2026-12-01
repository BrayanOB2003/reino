import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';
import 'package:simulation/simulation.dart';

import 'components/island.dart';
import 'components/pawn_component.dart';
import 'components/tree_component.dart';

/// Tamaño de un tile en píxeles. La simulación trabaja en tiles; aquí se pasa a píxeles.
const double tileSize = 64;

Vector2 toPixels(TilePos pos) => Vector2(pos.x * tileSize, pos.y * tileSize);

/// El juego en Flame: solo dibuja el estado de [Realm] y captura entrada.
/// La simulación avanza con pasos fijos, separada de los fotogramas de pantalla.
class ReinoGame extends FlameGame {
  ReinoGame({required this.balance});

  final Balance balance;
  late final Realm sim;

  /// Recursos para la interfaz de Flutter.
  final ValueNotifier<Map<Resource, int>> stock = ValueNotifier({for (final r in Resource.values) r: 0});

  double _accumulator = 0;

  static const islandWidth = 16;
  static const islandHeight = 10;

  @override
  Color backgroundColor() => const Color(0xFF47ABA9); // agua

  @override
  Future<void> onLoad() async {
    sim = Realm(
      balance: balance,
      castle: const TilePos(5.5, 5),
      trees: const [
        TilePos(11, 2.5),
        TilePos(12.5, 3.5),
        TilePos(13, 6),
        TilePos(11.5, 7.5),
        TilePos(2, 2.5),
        TilePos(2.5, 7.5),
      ],
      pawns: 4,
    );

    await world.add(Island(tilesWide: islandWidth, tilesHigh: islandHeight));
    final castle = SpriteComponent(
      sprite: await Sprite.load('buildings/blue/castle.png'),
      anchor: const Anchor(0.5, 0.8),
      position: toPixels(sim.castle),
    )..priority = sim.castle.y.round() * 10;
    await world.add(castle);
    for (final tree in sim.trees) {
      await world.add(TreeComponent(tree));
    }
    for (final pawn in sim.pawns) {
      await world.add(PawnComponent(pawn));
    }

    camera.viewfinder
      ..visibleGameSize = Vector2(islandWidth * tileSize, islandHeight * tileSize)
      ..position = Vector2(islandWidth * tileSize / 2, islandHeight * tileSize / 2)
      ..anchor = Anchor.center;
  }

  @override
  void update(double dt) {
    // Pasos fijos: la simulación no depende de los FPS del dispositivo.
    _accumulator += dt.clamp(0, 0.25);
    final step = balance.secondsPerTick;
    var ticked = false;
    while (_accumulator >= step) {
      sim.tick();
      _accumulator -= step;
      ticked = true;
    }
    if (ticked && !mapEquals(stock.value, sim.stock)) stock.value = Map.of(sim.stock);
    super.update(dt);
  }
}
