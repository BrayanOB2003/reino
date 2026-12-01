import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  test('dónde se puede colocar una casa', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    expect(realm.canPlace(BuildingKind.house, const Cell(5, 3)), Placement.ok);
    expect(realm.canPlace(BuildingKind.house, const Cell(0, 0)), Placement.blocked, reason: 'castillo');
    expect(realm.canPlace(BuildingKind.house, const Cell(0, 1)), Placement.blocked, reason: 'puerta');
    expect(realm.canPlace(BuildingKind.house, const Cell(11, 3)), Placement.blocked, reason: 'se sale del mapa');
    realm.stock[Resource.wood] = 5;
    expect(realm.canPlace(BuildingKind.house, const Cell(5, 3)), Placement.tooExpensive);
  });

  test('colocar una casa cobra la madera y bloquea sus celdas', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.issue(const PlaceBuilding(BuildingKind.house, Cell(5, 3)));
    realm.tick();
    expect(realm.stock[Resource.wood], 10);
    expect(realm.buildings, hasLength(1));
    expect(realm.grid.isWalkable(5, 3), isFalse);
    expect(realm.grid.isWalkable(6, 4), isFalse);
    expect(realm.canPlace(BuildingKind.house, const Cell(6, 4)), Placement.blocked, reason: 'ya hay una obra');
  });

  test('una orden de colocar sin madera se ignora', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.stock[Resource.wood] = 0;
    realm.issue(const PlaceBuilding(BuildingKind.house, Cell(5, 3)));
    realm.tick();
    expect(realm.buildings, isEmpty);
  });

  test('los constructores terminan la casa y sube el hueco de población', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.stock[Resource.meat] = 0; // que no nazcan peones durante la prueba
    realm.issue(const PlaceBuilding(BuildingKind.house, Cell(5, 3)));
    realm.advance(20); // 3 constructores × 10 s de obra / 3 + el camino
    final house = realm.buildings.single;
    expect(house.done, isTrue);
    expect(realm.populationCap, growthBalance.castlePopulation + 4);
    expect(house.builders, isEmpty, reason: 'liberan los sitios al terminar');
  });

  test('varios constructores terminan antes que uno solo', () {
    double timeToBuild(int builders) {
      final realm = Realm(balance: growthBalance, map: openMap(), jobs: {Job.none: builders});
      realm.stock[Resource.wood] = 10;
      realm.issue(const PlaceBuilding(BuildingKind.house, Cell(5, 3)));
      while (!(realm.buildings.isNotEmpty && realm.buildings.single.done)) {
        realm.tick();
        if (realm.elapsedSeconds > 120) fail('no terminó');
      }
      return realm.elapsedSeconds;
    }

    expect(timeToBuild(3), lessThan(timeToBuild(1) * 0.6));
  });

  test('quien camina por donde se coloca una obra recalcula su camino y la rodea', () {
    final realm = Realm(
      balance: growthBalance,
      map: mapFrom([
        'C...........',
        '............',
        '............',
        '...........T',
      ]),
      jobs: {Job.woodcutter: 1},
    );
    realm.stock[Resource.wood] = 20;
    realm.advance(1);
    realm.issue(const PlaceBuilding(BuildingKind.house, Cell(5, 1)));
    for (var i = 0; i < 300; i++) {
      realm.tick();
      final pawn = realm.pawns.first;
      expect(realm.buildings.single.occupies(Cell.of(pawn.pos)), isFalse, reason: 'no atraviesa la obra');
    }
    expect(realm.pawns.first.state, isNot(PawnState.idle));
  });

  test('con las mismas órdenes en los mismos ticks, la partida es idéntica', () {
    Realm play() {
      final realm = Realm.newGame(balance: growthBalance, map: mapFrom([
        'C.......T...',
        '............',
        '....S.S.....',
        '.......G....',
      ]), seed: 9);
      realm.issue(const SetJobTarget(Job.woodcutter, 1));
      realm.issue(const SetJobTarget(Job.shepherd, 1));
      realm.advance(3);
      realm.issue(const PlaceBuilding(BuildingKind.house, Cell(2, 1)));
      realm.advance(60);
      return realm;
    }

    final a = play(), b = play();
    expect(a.summary(), b.summary());
    expect([for (final p in a.pawns) p.pos.toString()], [for (final p in b.pawns) p.pos.toString()]);
  });
}
