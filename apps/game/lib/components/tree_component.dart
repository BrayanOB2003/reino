import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Árbol animado del pack (8 fotogramas de 192×256). Cuando se agota pasa a tocón.
class TreeComponent extends SpriteAnimationComponent with HasGameReference<ReinoGame> {
  TreeComponent(this.tree)
      : super(
          size: Vector2(192, 256),
          anchor: const Anchor(0.5, 0.85),
          position: toPixels(tree.pos),
          priority: (tree.pos.y * 10).round(),
        );

  final Tree tree;
  late final Sprite _stump;
  bool _isStump = false;

  @override
  Future<void> onLoad() async {
    final variant = tree.id % 2 + 1; // árboles 1 y 2 tienen el mismo tamaño (192×256)
    final image = await game.images.load('resources/wood/tree_$variant.png');
    animation = SpriteAnimation.fromFrameData(
      image,
      SpriteAnimationData.sequenced(amount: 8, stepTime: 0.1, textureSize: Vector2(192, 256)),
    );
    _stump = await Sprite.load('resources/wood/stump_$variant.png', images: game.images);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (tree.isStump && !_isStump) {
      _isStump = true;
      playing = false;
      animation = SpriteAnimation.spriteList([_stump], stepTime: 1);
    }
  }
}
