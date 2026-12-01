import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../animation/animation_catalog.dart';
import '../reino_game.dart';

/// Peón. Solo dibuja: lee el [Pawn] de la simulación y elige animación (según oficio,
/// estado y carga), posición, orden de dibujo y hacia dónde mira.
class PawnComponent extends SpriteAnimationGroupComponent<String> with HasGameReference<ReinoGame> {
  PawnComponent(this.pawn)
      // Los pies están hacia el 68 % de la altura del fotograma de 192×192.
      : super(size: Vector2.all(192), anchor: const Anchor(0.5, 0.68));

  final Pawn pawn;

  /// Herramienta de cada oficio. Los peones sin oficio construyen con el martillo.
  static const _tools = {
    Job.woodcutter: 'axe',
    Job.miner: 'pickaxe',
    Job.shepherd: 'knife',
    Job.none: 'hammer',
  };
  static const _cargo = {Resource.wood: 'wood', Resource.gold: 'gold', Resource.meat: 'meat'};

  /// Todas las animaciones del peón (se cargan una vez y se comparten entre peones).
  static const sheets = [
    'idle', 'run', //
    'idle_axe', 'run_axe', 'interact_axe',
    'idle_pickaxe', 'run_pickaxe', 'interact_pickaxe',
    'idle_knife', 'run_knife', 'interact_knife',
    'idle_hammer', 'run_hammer', 'interact_hammer',
    'run_wood', 'run_gold', 'run_meat',
  ];

  static Future<Map<String, SpriteAnimation>> loadAll(AnimationCatalog catalog) async => {
        for (final name in sheets) name: await catalog.animation('units/blue/pawn/$name.png'),
      };

  /// Nombre de la animación para el estado actual.
  String get _sheet {
    final tool = _tools[pawn.job];
    switch (pawn.state) {
      case PawnState.carrying:
        return 'run_${_cargo[pawn.cargo] ?? 'wood'}';
      case PawnState.working:
        return tool == null ? 'idle' : 'interact_$tool';
      case PawnState.walkingToWork:
        return tool == null ? 'run' : 'run_$tool';
      case PawnState.idle:
        // Un constructor sin obra espera con las manos vacías.
        if (pawn.job == Job.none) return 'idle';
        return tool == null ? 'idle' : 'idle_$tool';
    }
  }

  @override
  Future<void> onLoad() async {
    animations = game.pawnAnimations;
    _sync();
  }

  void _sync() {
    current = _sheet;
    position = toPixels(pawn.pos);
    priority = depthOf(pawn.pos.y);
    if (pawn.facingLeft != isFlippedHorizontally) flipHorizontally();
  }

  @override
  void update(double dt) {
    _sync();
    super.update(dt);
  }
}
