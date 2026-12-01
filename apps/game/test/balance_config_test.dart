import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:simulation/simulation.dart';

void main() {
  test('balance.json del juego es válido y define los tres recursos', () {
    final json = jsonDecode(File('assets/data/balance.json').readAsStringSync()) as Map<String, dynamic>;
    final balance = Balance.fromJson(json);
    expect(balance.ticksPerSecond, greaterThan(0));
    expect(balance.gather.keys, containsAll(Resource.values));
  });

  test('el mapa de prueba se carga y la simulación avanza con él', () {
    final map = GameMap.fromTmx(File('assets/tiles/test_island.tmx').readAsStringSync());
    final balance = Balance.fromJson(
        jsonDecode(File('assets/data/balance.json').readAsStringSync()) as Map<String, dynamic>);
    final realm = Realm(balance: balance, map: map, jobs: {Job.woodcutter: 2, Job.miner: 1, Job.shepherd: 1});
    realm.advance(180);
    for (final r in Resource.values) {
      expect(realm.stock[r], greaterThan(0), reason: r.name);
    }
  });
}
