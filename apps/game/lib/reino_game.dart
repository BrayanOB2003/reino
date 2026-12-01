import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_tiled/flame_tiled.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:simulation/simulation.dart';

import 'animation/animation_catalog.dart';
import 'components/building_component.dart';
import 'components/pawn_component.dart';
import 'components/placement_ghost.dart';
import 'components/resource_node_component.dart';

/// Tamaño de un tile en píxeles. La simulación trabaja en tiles; aquí se pasa a píxeles.
const double tileSize = 64;

Vector2 toPixels(TilePos pos) => Vector2(pos.x * tileSize, pos.y * tileSize);

/// Orden de dibujo: lo que está más abajo en el mapa se dibuja delante.
int depthOf(double tileY) => (tileY * 100).round();

/// El juego en Flame: dibuja el estado de [Realm] y recibe la cámara y las órdenes del
/// jugador. La simulación avanza con pasos fijos, separada de los fotogramas de pantalla.
/// Nunca cambia la simulación directamente: le manda órdenes con [Realm.issue].
class ReinoGame extends FlameGame {
  ReinoGame({required this.balance, required this.mapFile, this.jobs, this.seed = 1});

  final Balance balance;

  /// Archivo `.tmx` dentro de `assets/tiles/`.
  final String mapFile;

  /// Peones iniciales por oficio (pruebas). Si es null, partida nueva según [Balance].
  final Map<Job, int>? jobs;
  final int seed;

  late final Realm sim;
  late final AnimationCatalog catalog;
  late final Map<String, SpriteAnimation> pawnAnimations;

  /// Se llama cuando cambia el resumen de la partida (la interfaz lo escucha).
  void Function(RealmSummary)? onSummary;

  /// Se llama en modo construcción con la validez del sitio actual.
  void Function(Placement?)? onPlacement;

  final Set<ResourceNode> _drawnNodes = {};
  int _drawnPawns = 0;
  int _drawnBuildings = 0;
  double _accumulator = 0;
  PlacementGhost? _ghost;

  late Vector2 _mapSize;
  double _minZoom = 0.1;

  @override
  Color backgroundColor() => const Color(0xFF47ABA9); // agua

  @override
  Future<void> onLoad() async {
    catalog = await AnimationCatalog.load(images);
    pawnAnimations = await PawnComponent.loadAll(catalog);
    // Sprites de edificios precargados: la vista previa y las obras aparecen al instante.
    await images.loadAll([
      'buildings/blue/house_1.png',
      'buildings/blue/house_2.png',
      'buildings/blue/house_3.png',
      'legacy/factions/knights/buildings/house/house_construction.png',
    ]);
    final tmx = await assets.readFile('tiles/$mapFile');
    final map = GameMap.fromTmx(tmx);
    final jobs = this.jobs;
    sim = jobs == null
        ? Realm.newGame(balance: balance, map: map, seed: seed)
        : Realm(balance: balance, map: map, jobs: jobs, seed: seed);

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
    _syncEntities();

    _mapSize = Vector2(map.grid.width * tileSize, map.grid.height * tileSize);
    camera.viewfinder
      ..anchor = Anchor.center
      ..position = toPixels(sim.door.center);
    _fitZoom(initial: true);
    _applyDebugCamera();
    onSummary?.call(sim.summary());
  }

  // ---------- cámara ----------

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _fitZoom();
  }

  /// El zoom mínimo muestra el mapa entero; al empezar se ven unos 14 tiles de ancho.
  void _fitZoom({bool initial = false}) {
    final screen = canvasSize;
    if (screen.x == 0) return;
    _minZoom = math.min(screen.x / _mapSize.x, screen.y / _mapSize.y);
    final zoom = initial ? math.max(_minZoom, screen.x / (14 * tileSize)) : camera.viewfinder.zoom;
    camera.viewfinder.zoom = zoom.clamp(_minZoom, 2.0);
    _clampCamera();
  }

  /// Desplaza la cámara [screenDelta] píxeles de pantalla (arrastrar el mapa).
  void panBy(Vector2 screenDelta) {
    camera.viewfinder.position -= screenDelta / camera.viewfinder.zoom;
    _clampCamera();
  }

  /// Acerca o aleja multiplicando el zoom por [factor], manteniendo fijo el punto
  /// [screenFocus] de la pantalla.
  void zoomBy(double factor, Vector2 screenFocus) {
    final vf = camera.viewfinder;
    final before = camera.globalToLocal(screenFocus);
    vf.zoom = (vf.zoom * factor).clamp(_minZoom, 2.0);
    final after = camera.globalToLocal(screenFocus);
    vf.position += before - after;
    _clampCamera();
  }

  void _clampCamera() {
    final vf = camera.viewfinder;
    final half = canvasSize / (2 * vf.zoom);
    double clampAxis(double v, double halfView, double extent) =>
        halfView * 2 >= extent ? extent / 2 : v.clamp(halfView, extent - halfView);
    vf.position = Vector2(clampAxis(vf.position.x, half.x, _mapSize.x), clampAxis(vf.position.y, half.y, _mapSize.y));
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
      ..zoom = canvasSize.x / (tiles * tileSize)
      ..position = Vector2(focus[0] * tileSize, focus[1] * tileSize);
  }

  // ---------- modo construcción ----------

  /// Empieza a colocar [kind] (o termina, con null). La vista previa sigue el centro de la pantalla.
  void setPlacement(BuildingKind? kind) {
    _ghost?.removeFromParent();
    _ghost = null;
    if (kind != null) world.add(_ghost = PlacementGhost(kind));
    onPlacement?.call(null);
  }

  /// Coloca el edificio de la vista previa donde está. Devuelve si se pudo.
  bool confirmPlacement() {
    final ghost = _ghost;
    if (ghost == null || sim.canPlace(ghost.kind, ghost.cell) != Placement.ok) return false;
    sim.issue(PlaceBuilding(ghost.kind, ghost.cell));
    setPlacement(null);
    return true;
  }

  // ---------- entidades ----------

  /// Crea los componentes de lo que aún no se dibuja: ovejas recién nacidas, peones nuevos, obras.
  void _syncEntities() {
    for (final node in sim.nodes) {
      if (node.removed || !_drawnNodes.add(node)) continue;
      world.add(ResourceNodeComponent(node));
    }
    for (; _drawnPawns < sim.pawns.length; _drawnPawns++) {
      world.add(PawnComponent(sim.pawns[_drawnPawns]));
    }
    for (; _drawnBuildings < sim.buildings.length; _drawnBuildings++) {
      world.add(BuildingComponent(sim.buildings[_drawnBuildings]));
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
      _syncEntities();
      onSummary?.call(sim.summary());
    }
    super.update(dt);
    final ghost = _ghost;
    if (ghost != null && ghost.isLoaded) onPlacement?.call(ghost.check);
  }
}
