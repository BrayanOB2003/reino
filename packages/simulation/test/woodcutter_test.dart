import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

const balance = Balance(
  ticksPerSecond: 10,
  pawnSpeed: 1, // 1 tile por segundo: fácil de calcular
  carryCapacity: 3,
  chopSecondsPerUnit: 2,
  woodPerTree: 6,
);

void main() {
  test('un leñador entrega su primera carga en el tiempo que dice la fórmula', () {
    // Árbol a 5 tiles; se trabaja a 0,6 del árbol -> 4,4 tiles de ida y de vuelta.
    // Viaje = 4,4 (ida) + 3 × 2 (talar) + 4,4 (vuelta) = 14,8 s.
    final world = Realm(balance: balance, castle: const TilePos(0, 0), trees: const [TilePos(5, 0)], pawns: 1);

    world.advance(14.5);
    expect(world.stock[Resource.wood], 0, reason: 'todavía no ha llegado al castillo');

    world.advance(0.5);
    expect(world.stock[Resource.wood], 3);
  });

  test('el árbol se agota y queda como tocón', () {
    final world = Realm(balance: balance, castle: const TilePos(0, 0), trees: const [TilePos(5, 0)], pawns: 1);
    world.advance(60);
    expect(world.trees.single.isStump, isTrue);
    expect(world.stock[Resource.wood], balance.woodPerTree);
  });

  test('va al árbol más cercano que aún tenga madera', () {
    final world = Realm(
      balance: balance,
      castle: const TilePos(0, 0),
      trees: const [TilePos(10, 0), TilePos(3, 0)],
      pawns: 1,
    );
    world.tick();
    expect(world.pawns.single.treeId, 1);
  });

  test('la simulación es determinista', () {
    Realm build() => Realm(
          balance: balance,
          castle: const TilePos(0, 0),
          trees: const [TilePos(4, 2), TilePos(-3, 1), TilePos(6, -2)],
          pawns: 3,
        );
    final a = build()..advance(45);
    final b = build()..advance(45);
    expect(a.stock, b.stock);
    expect([for (final p in a.pawns) p.pos.toString()], [for (final p in b.pawns) p.pos.toString()]);
  });

  test('balance se lee y se escribe como JSON', () {
    expect(Balance.fromJson(balance.toJson()).toJson(), balance.toJson());
  });
}
