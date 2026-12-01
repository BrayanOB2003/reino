import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  test('la primera entrega llega cuando dice la fórmula de ritmos', () {
    // Puerta en (0,1) -> centro (0.5, 1.5). Árbol en (5,1) -> centro (5.5, 1.5).
    // Se trabaja a 0.75 del árbol: (4.75, 1.5). Ida = vuelta = 4.25 tiles a 1 tile/s.
    // Viaje = 4.25 + 3 unidades × 2 s + 4.25 = 14.5 s.
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C......',
        '.....T.',
      ]),
      jobs: {Job.woodcutter: 1},
    );
    realm.advance(14.4);
    expect(realm.stock[Resource.wood], 0, reason: 'todavía no ha llegado');
    realm.advance(0.4);
    expect(realm.stock[Resource.wood], 3);
  });

  test('el minero agota el oro: la piedra desaparece y su celda queda libre', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C.....',
        '....G.',
      ]),
      jobs: {Job.miner: 1},
    );
    realm.advance(80);
    expect(realm.stock[Resource.gold], 6);
    final gold = realm.nodes.single;
    expect(gold.removed, isTrue);
    expect(realm.grid.isWalkable(4, 1), isTrue);
  });

  test('el pastor sacrifica una oveja y trae toda su carne', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C.....',
        '......',
        '....S.',
      ]),
      jobs: {Job.shepherd: 1},
    );
    realm.advance(60);
    expect(realm.stock[Resource.meat], 4);
    expect(realm.nodes.single.removed, isTrue);
  });

  test('cada nodo admite como mucho dos peones (uno por lado)', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C......',
        '...T...',
      ]),
      jobs: {Job.woodcutter: 3},
    );
    var sawWaiting = false;
    for (var i = 0; i < 100; i++) {
      realm.tick();
      final atTree = realm.pawns.where((p) => p.nodeId == 0).length;
      expect(atTree, lessThanOrEqualTo(2));
      if (realm.pawns.any((p) => p.nodeId == null && p.carrying == 0)) sawWaiting = true;
    }
    expect(sawWaiting, isTrue, reason: 'el tercero espera su turno');
  });

  test('rodea los obstáculos para llegar al recurso', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C..R...',
        '...R.T.',
        '...R...',
        '.......',
      ]),
      jobs: {Job.woodcutter: 1},
    );
    realm.advance(60);
    expect(realm.stock[Resource.wood], greaterThan(0));
  });

  test('el leñador pasa al siguiente árbol cuando uno se agota', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C........',
        '...T...T.',
      ]),
      jobs: {Job.woodcutter: 1},
    );
    realm.advance(90);
    expect(realm.stock[Resource.wood], greaterThan(6));
  });
}
