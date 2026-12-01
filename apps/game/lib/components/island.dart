import 'package:flame/components.dart';

import '../reino_game.dart';

/// Isla de hierba rectangular hecha con el tileset del pack (bloque de 3×3 de arriba a la izquierda:
/// esquinas, bordes y centro). Provisional hasta tener el mapa de Tiled.
class Island extends PositionComponent {
  Island({required this.tilesWide, required this.tilesHigh}) : super(priority: -1000);

  final int tilesWide;
  final int tilesHigh;

  @override
  Future<void> onLoad() async {
    final image = await (findGame()! as ReinoGame).images.load('terrain/tileset/tilemap_color_1.png');
    Sprite tile(int col, int row) =>
        Sprite(image, srcPosition: Vector2(col * tileSize, row * tileSize), srcSize: Vector2.all(tileSize));

    for (var y = 0; y < tilesHigh; y++) {
      for (var x = 0; x < tilesWide; x++) {
        final col = x == 0 ? 0 : (x == tilesWide - 1 ? 2 : 1);
        final row = y == 0 ? 0 : (y == tilesHigh - 1 ? 2 : 1);
        add(SpriteComponent(
          sprite: tile(col, row),
          position: Vector2(x * tileSize, y * tileSize),
          size: Vector2.all(tileSize),
        ));
      }
    }
  }
}
