import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_tiled/flame_tiled.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:simulation/simulation.dart';

import 'animation/animation_catalog.dart';
import 'components/pawn_component.dart';
import 'components/resource_node_component.dart';

/// Tamaño de un tile en píxeles. La simulación trabaja en tiles; aquí se pasa a píxeles.
const double tileSize = 64;

Vector2 toPixels(TilePos pos) => Vector2(pos.x * tileSize, pos.y * tileSize);

/// Orden de dibujo: lo que está más abajo en el mapa se dibuja delante.
int depthOf(double tileY) => (tileY * 100).round();

/// El juego en Flame: dibuja el estado de [Realm] y (más adelante) captura entrada.
/// La simulación avanza con pasos fijos, separada de los fotogramas de pantalla.
class ReinoGame extends FlameGame {
  ReinoGame({required this.balance, required this.mapFile, required this.jobs, this.seed = 1});

  final Balance balance;

  /// Archivo `.tmx` dentro de `assets/tiles/`.
  final String mapFile;
  final Map<Job, int> jobs;
  final int seed;

  late final Realm sim;
  late final AnimationCatalog catalog;

  /// Recursos para la interfaz de Flutter.
  final ValueNotifier<Map<Resource, int>> stock = ValueNotifier({for (final r in Resource.values) r: 0});

  final Set<ResourceNode> _drawnNodes = {};
  double _accumulator = 0;

  @override
  Color backgroundColor() => const Color(0xFF47ABA9); // agua

  @override
  Future<void> onLoad() async {
    catalog = await AnimationCatalog.load(images);
    final tmx = await assets.readFile('tiles/$mapFile');
    final map = GameMap.fromTmx(tmx);
    sim = Realm(balance: balance, map: map, jobs: jobs, seed: seed);

    final tiled = await TiledComponent.load(mapFile, Vector2.all(tileSize));
    tiled.priority = -1000000;
    await world.add(tiled);

    for (final e in map.ofKind(EntityKind.castle)) {
      await world.add(SpriteComponent(
        sprite: await Sprite.load('buildings/blue/castle.png', images: images),
        size: Vector2(e.width * tileSize, e.height * tileSize),
        position: Vector2(e.cell.x * tileSize, e.cell.y * tileSize),
        priority: depthOf((e.cell.y + e.height).toDouble()),
      ));
    }
    var rock = 0;
    for (final e in map.ofKind(EntityKind.rock)) {
      await world.add(SpriteComponent(
        sprite: await Sprite.load('terrain/decorations/rocks/rock_${rock++ % 4 + 1}.png', images: images),
        size: Vector2.all(tileSize),
        position: Vector2(e.cell.x * tileSize, e.cell.y * tileSize),
        priority: depthOf(e.cell.y + 0.8),
      ));
    }
    await _addNewNodes();
    for (final pawn in sim.pawns) {
      await world.add(PawnComponent(pawn));
    }

    final mapSize = Vector2(map.grid.width * tileSize, map.grid.height * tileSize);
    camera.viewfinder
      ..visibleGameSize = mapSize
      ..position = mapSize / 2
      ..anchor = Anchor.center;
    _applyDebugCamera();
  }

  /// Solo en web, para revisar detalles: `?focus=x,y&tiles=n` centra la cámara en la celda
  /// (x, y) mostrando n tiles de ancho.
  void _applyDebugCamera() {
    if (!kIsWeb) return;
    final q = Uri.base.queryParameters;
    final focus = q['focus']?.split(',').map(double.parse).toList();
    if (focus == null || focus.length != 2) return;
    final tiles = double.tryParse(q['tiles'] ?? '') ?? 8;
    camera.viewfinder
      ..visibleGameSize = Vector2(tiles * tileSize, tiles * tileSize * 0.6)
      ..position = Vector2(focus[0] * tileSize, focus[1] * tileSize);
  }

  /// Crea los componentes de nodos que aún no se dibujan (p. ej. ovejas recién nacidas).
  Future<void> _addNewNodes() async {
    for (final node in sim.nodes) {
      if (node.removed || !_drawnNodes.add(node)) continue;
      await world.add(ResourceNodeComponent(node));
    }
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
    if (ticked) {
      if (sim.nodes.length != _drawnNodes.length) _addNewNodes();
      if (!mapEquals(stock.value, sim.stock)) stock.value = Map.of(sim.stock);
    }
    super.update(dt);
  }
}
