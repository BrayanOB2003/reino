import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  test('el tocón vuelve a ser árbol', () {
    final realm = Realm(balance: testBalance, map: mapFrom(['C...', '..T.']));
    final tree = realm.nodes.single..amount = 0;
    realm.advance(29.9);
    expect(tree.isEmpty, isTrue);
    realm.advance(0.2);
    expect(tree.amount, tree.maxAmount);
  });

  test('con dos ovejas o más nacen ovejas nuevas', () {
    final realm = Realm(balance: testBalance, map: mapFrom(['C.....', '......', '.S.S..', '......']));
    realm.advance(10.1);
    expect(realm.nodes.where((n) => n.kind == NodeKind.sheep), hasLength(3));
  });

  test('una oveja sola no se reproduce', () {
    final realm = Realm(balance: testBalance, map: mapFrom(['C.....', '......', '.S....']));
    realm.advance(60);
    expect(realm.nodes, hasLength(1));
  });

  test('las ovejas pastan sin salir de las celdas transitables', () {
    final realm = Realm(balance: testBalance, map: mapFrom(['C.....', '..R...', '.S.S..', '......']));
    for (var i = 0; i < 600; i++) {
      realm.tick();
      for (final sheep in realm.nodes) {
        expect(realm.grid.isWalkableCell(Cell.of(sheep.pos)), isTrue);
      }
    }
  });
}
