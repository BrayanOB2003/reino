import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Peón leñador. Solo dibuja: lee el estado del [Pawn] de la simulación y elige
/// la animación, la posición y hacia dónde mira (el sprite se voltea para la izquierda).
class PawnComponent extends SpriteAnimationGroupComponent<PawnState> with HasGameReference<ReinoGame> {
  PawnComponent(this.pawn) : super(size: Vector2.all(192), anchor: const Anchor(0.5, 0.6));

  final Pawn pawn;

  static const _sheets = {
    PawnState.idle: ('idle_axe', 8),
    PawnState.walkingToWork: ('run_axe', 6),
    PawnState.working: ('interact_axe', 6),
    PawnState.carrying: ('run_wood', 6),
  };

  @override
  Future<void> onLoad() async {
    animations = {
      for (final entry in _sheets.entries)
        entry.key: SpriteAnimation.fromFrameData(
          await game.images.load('units/blue/pawn/${entry.value.$1}.png'),
          SpriteAnimationData.sequenced(amount: entry.value.$2, stepTime: 0.1, textureSize: Vector2.all(192)),
        ),
    };
    current = pawn.state;
    position = toPixels(pawn.pos);
  }

  @override
  void update(double dt) {
    current = pawn.state;
    position = toPixels(pawn.pos);
    priority = (pawn.pos.y * 10).round();
    if (pawn.facingLeft != isFlippedHorizontally) flipHorizontally();
    super.update(dt);
  }
}
