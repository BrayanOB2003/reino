import 'dart:ui';

import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Edificio del jugador: en obras (sprite de construcción y barra de progreso) o terminado.
class BuildingComponent extends SpriteComponent with HasGameReference<ReinoGame> {
  BuildingComponent(this.building);

  final Building building;
  late final Sprite _construction;
  late final Sprite _finished;
  bool _shownDone = false;

  static final _barBack = Paint()..color = const Color(0xCC2B2118);
  static final _barFill = Paint()..color = const Color(0xFFF2C14E);

  @override
  Future<void> onLoad() async {
    // Las casas miden 128×192 (2×3 tiles): ocupan las 2×2 celdas de abajo.
    _construction = await Sprite.load('legacy/factions/knights/buildings/house/house_construction.png', images: game.images);
    _finished = await Sprite.load('buildings/blue/house_${building.id % 3 + 1}.png', images: game.images);
    size = Vector2(building.width * tileSize, (building.height + 1) * tileSize);
    position = Vector2(building.cell.x * tileSize, (building.cell.y - 1) * tileSize);
    priority = depthOf((building.cell.y + building.height).toDouble());
    sprite = building.done ? _finished : _construction;
  }

  @override
  void update(double dt) {
    if (building.done && !_shownDone) {
      _shownDone = true;
      sprite = _finished;
    }
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (building.done) return;
    final total = game.balance.buildings[building.kind]!.buildSeconds;
    final ratio = (building.progress / total).clamp(0.0, 1.0);
    final bar = Rect.fromLTWH(16, size.y - 14, size.x - 32, 8);
    canvas.drawRRect(RRect.fromRectAndRadius(bar.inflate(2), const Radius.circular(4)), _barBack);
    canvas.drawRect(Rect.fromLTWH(bar.left, bar.top, bar.width * ratio, bar.height), _barFill);
  }
}
