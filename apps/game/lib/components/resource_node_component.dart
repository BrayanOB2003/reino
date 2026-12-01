import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Dibuja un nodo de recursos de la simulación: árbol (o tocón), piedra de oro u oveja
/// (o la carne que queda al sacrificarla). Desaparece cuando el nodo se retira del mapa.
class ResourceNodeComponent extends SpriteAnimationGroupComponent<String> with HasGameReference<ReinoGame> {
  ResourceNodeComponent(this.node) : super();

  final ResourceNode node;
  late final int _variant = node.id % 4 + 1;

  @override
  Future<void> onLoad() async {
    final c = game.catalog;
    switch (node.kind) {
      case NodeKind.tree:
        // Árboles 1 y 2 miden 192×256; el tronco está al ~92 % de la altura.
        final v = _variant <= 2 ? _variant : _variant - 2;
        size = Vector2(192, 256);
        anchor = const Anchor(0.5, 0.92);
        animations = {
          'tree': await c.animation('resources/wood/tree_$v.png'),
          'stump': await c.animation('resources/wood/stump_$v.png'),
        };
      case NodeKind.gold:
        size = Vector2.all(128);
        anchor = const Anchor(0.5, 0.6);
        animations = {'gold': await c.animation('resources/gold/gold_stone_$_variant.png')};
      case NodeKind.sheep:
        size = Vector2.all(128);
        anchor = const Anchor(0.5, 0.64);
        animations = {
          'idle': await c.animation('resources/meat/sheep_idle.png'),
          'move': await c.animation('resources/meat/sheep_move.png'),
          'grass': await c.animation('resources/meat/sheep_grass.png'),
          'meat': await c.animation('resources/meat/meat_resource.png'),
        };
    }
    _sync();
  }

  /// Árboles y oro se dibujan apoyados en la parte de abajo de su celda.
  TilePos get _feet => node.kind == NodeKind.sheep ? node.pos : TilePos(node.pos.x, node.pos.y + 0.3);

  String get _state => switch (node.kind) {
        NodeKind.tree => node.isEmpty ? 'stump' : 'tree',
        NodeKind.gold => 'gold',
        NodeKind.sheep => node.slaughtered ? 'meat' : (node.isMoving ? 'move' : (node.id.isEven ? 'grass' : 'idle')),
      };

  void _sync() {
    final state = _state;
    if (state == 'meat' && current != 'meat') {
      // La carne es un icono de 64×64 y se dibujaba en la caja de 128 de la oveja (el doble).
      // Al 75 % queda algo más pequeña que la oveja; apoyada en el suelo (el dibujo termina
      // al ~80 % de la altura).
      size = Vector2.all(48);
      anchor = const Anchor(0.5, 0.8);
    }
    current = state;
    position = toPixels(_feet);
    priority = depthOf(_feet.y);
    if (node.kind == NodeKind.sheep && node.facingLeft != isFlippedHorizontally) flipHorizontally();
  }

  @override
  void update(double dt) {
    if (node.removed) {
      removeFromParent();
      return;
    }
    _sync();
    super.update(dt);
  }
}
