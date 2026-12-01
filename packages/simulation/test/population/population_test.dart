import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  test('nacen peones mientras haya carne y hueco; cada uno cuesta carne', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    expect(realm.pawns, hasLength(3));
    realm.advance(5.1);
    expect(realm.pawns, hasLength(4));
    expect(realm.stock[Resource.meat], 2);
    realm.advance(5.1);
    expect(realm.pawns, hasLength(5));
    expect(realm.stock[Resource.meat], 0);
    realm.advance(30);
    expect(realm.pawns, hasLength(5), reason: 'sin carne no nacen más');
  });

  test('sin hueco de población no nacen aunque sobre carne', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.stock[Resource.meat] = 100;
    realm.advance(60);
    expect(realm.pawns, hasLength(growthBalance.castlePopulation));
  });

  test('si no queda ningún peón, nace uno gratis', () {
    final realm = Realm(balance: growthBalance, map: openMap());
    expect(realm.pawns, isEmpty);
    realm.tick();
    expect(realm.pawns, hasLength(1));
  });
}
