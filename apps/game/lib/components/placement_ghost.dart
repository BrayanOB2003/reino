import 'dart:ui';

import 'package:flame/components.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Vista previa del edificio que se va a colocar: sigue la celda bajo el centro de la
/// pantalla (se mueve arrastrando el mapa) y se tiñe de verde o rojo según sea válido.
class PlacementGhost extends PositionComponent with HasGameReference<ReinoGame> {
  PlacementGhost(this.kind) : super(priority: 1 << 30);

  final BuildingKind kind;
  late final Sprite _sprite;
  Cell cell = const Cell(0, 0);
  Placement check = Placement.blocked;

  static final _ok = Paint()..colorFilter = const ColorFilter.mode(Color(0x9944DD66), BlendMode.srcATop);
  static final _bad = Paint()..colorFilter = const ColorFilter.mode(Color(0xAAE04848), BlendMode.srcATop);
  static final _okFoot = Paint()..color = const Color(0x5544DD66);
  static final _badFoot = Paint()..color = const Color(0x66E04848);

  @override
  Future<void> onLoad() async {
    _sprite = await Sprite.load('buildings/blue/house_1.png', images: game.images);
  }

  @override
  void update(double dt) {
    final data = game.balance.buildings[kind]!;
    final center = game.camera.viewfinder.position;
    // La celda superior izquierda para que la huella quede centrada en la pantalla.
    cell = Cell((center.x / tileSize - data.width / 2).round(), (center.y / tileSize - data.height / 2).round());
    position = Vector2(cell.x * tileSize, cell.y * tileSize);
    size = Vector2(data.width * tileSize, data.height * tileSize);
    check = game.sim.canPlace(kind, cell);
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final ok = check == Placement.ok;
    canvas.drawRect(size.toRect(), ok ? _okFoot : _badFoot);
    _sprite.render(
      canvas,
      position: Vector2(0, -tileSize),
      size: Vector2(size.x, size.y + tileSize),
      overridePaint: ok ? _ok : _bad,
    );
  }
}
