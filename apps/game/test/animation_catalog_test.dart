import 'dart:io';

import 'package:flame/cache.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/animation/animation_catalog.dart';

/// Lee los assets del disco en vez del bundle de la app.
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(await File(key).readAsBytes());
}

void main() {
  late AnimationCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    catalog = await AnimationCatalog.load(Images(), bundle: _DiskBundle());
  });

  test('árboles 1 y 2: 8 fotogramas de 192×256', () {
    for (final n in [1, 2]) {
      final s = catalog.specFor('resources/wood/tree_$n.png', 1536, 256);
      expect([s.frameWidth, s.frameHeight, s.columns], [192, 256, 8]);
    }
  });

  test('tira por defecto: fotogramas cuadrados', () {
    final s = catalog.specFor('units/blue/pawn/run.png', 1152, 192);
    expect([s.frameWidth, s.frameHeight, s.columns, s.rows], [192, 192, 6, 1]);
  });

  test('imágenes fijas', () {
    final s = catalog.specFor('resources/wood/stump_1.png', 192, 256);
    expect([s.frameWidth, s.frameHeight, s.columns], [192, 256, 1]);
    final b = catalog.specFor('buildings/blue/castle.png', 320, 256);
    expect(b.columns, 1);
  });

  test('cuadrículas de la versión antigua', () {
    final s = catalog.specFor('legacy/factions/knights/troops/warrior/blue/warrior_blue.png', 1152, 1536);
    expect([s.frameWidth, s.columns, s.rows], [192, 6, 8]);
  });

  test('patrones: * dentro de una carpeta, ** cualquier ruta', () {
    // legacy/factions/*/buildings/** -> fija, aunque el ancho sea múltiplo del alto
    final s = catalog.specFor('legacy/factions/goblins/buildings/wood_house/goblin_house.png', 256, 128);
    expect(s.columns, 1);
    // tree_1.png no debe cazar tree_3.png
    final t3 = catalog.specFor('resources/wood/tree_3.png', 1536, 192);
    expect([t3.frameWidth, t3.columns], [192, 8]);
  });
}
