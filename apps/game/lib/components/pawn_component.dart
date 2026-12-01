import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Peón. Solo dibuja: lee el [Pawn] de la simulación y elige animación (según oficio,
/// estado y carga), posición, orden de dibujo y hacia dónde mira.
class PawnComponent extends SpriteAnimationGroupComponent<String> with HasGameReference<ReinoGame> {
  PawnComponent(this.pawn)
      // Los pies están hacia el 68 % de la altura del fotograma de 192×192.
      : super(size: Vector2.all(192), anchor: const Anchor(0.5, 0.68));

  final Pawn pawn;

  static const _tools = {Job.woodcutter: 'axe', Job.miner: 'pickaxe', Job.shepherd: 'knife'};
  static const _cargo = {Resource.wood: 'wood', Resource.gold: 'gold', Resource.meat: 'meat'};

  /// Nombre del sprite (sin extensión) para el estado actual.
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
        return tool == null ? 'idle' : 'idle_$tool';
    }
  }

  @override
  Future<void> onLoad() async {
    final tool = _tools[pawn.job];
    final names = <String>{
      'idle', 'run',
      if (tool != null) ...['idle_$tool', 'run_$tool', 'interact_$tool'],
      if (pawn.job.gathers != null) 'run_${_cargo[pawn.job.gathers]}',
    };
    animations = {
      for (final name in names) name: await game.catalog.animation('units/blue/pawn/$name.png'),
    };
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
