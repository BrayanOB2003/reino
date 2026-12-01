import 'dart:io';

import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

void main() {
  final tmx = File('../../apps/game/assets/tiles/test_island.tmx').readAsStringSync();
  final map = GameMap.fromTmx(tmx);

  test('lee el mapa de prueba de Tiled', () {
    expect(map.grid.width, 40);
    expect(map.grid.height, 26);
    expect(map.ofKind(EntityKind.castle), hasLength(1));
    expect(map.ofKind(EntityKind.tree), isNotEmpty);
    expect(map.ofKind(EntityKind.gold), isNotEmpty);
    expect(map.ofKind(EntityKind.sheep), isNotEmpty);
    expect(map.pasture, isNotNull);
  });

  test('el agua, las rocas, los árboles y el castillo bloquean; la puerta no', () {
    expect(map.grid.isWalkable(0, 0), isFalse, reason: 'agua');
    final rock = map.ofKind(EntityKind.rock).first.cell;
    expect(map.grid.isWalkableCell(rock), isFalse);
    final castle = map.ofKind(EntityKind.castle).first.cell;
    expect(map.grid.isWalkableCell(castle), isFalse);
    expect(map.grid.isWalkableCell(map.castleDoor), isTrue);
  });

  test('todos los recursos se pueden alcanzar desde la puerta', () {
    final astar = AStar(map.grid);
    for (final e in map.entities.where((e) => e.kind == EntityKind.tree || e.kind == EntityKind.gold)) {
      final left = Cell(e.cell.x - 1, e.cell.y);
      final right = Cell(e.cell.x + 1, e.cell.y);
      final reachable = [left, right].any((c) => map.grid.isWalkableCell(c) && astar.findPath(map.castleDoor, c) != null);
      expect(reachable, isTrue, reason: '${e.kind.name} en ${e.cell}');
    }
  });
}
