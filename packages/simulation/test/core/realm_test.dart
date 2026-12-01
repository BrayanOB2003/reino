import 'dart:convert';

import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  Realm build() => Realm(
        balance: testBalance,
        map: mapFrom([
          'C.........',
          '..T...G...',
          '....R.....',
          '.S..R..T..',
          '...S......',
        ]),
        jobs: {Job.woodcutter: 2, Job.miner: 1, Job.shepherd: 1, Job.wanderer: 3},
        seed: 42,
      );

  test('la simulación es determinista', () {
    final a = build()..advance(120);
    final b = build()..advance(120);
    expect(a.stock, b.stock);
    expect([for (final p in a.pawns) p.pos.toString()], [for (final p in b.pawns) p.pos.toString()]);
    expect([for (final n in a.nodes) n.pos.toString()], [for (final n in b.nodes) n.pos.toString()]);
  });

  test('balance se lee y se escribe como JSON', () {
    final json = jsonDecode(jsonEncode(testBalance.toJson())) as Map<String, dynamic>;
    expect(Balance.fromJson(json).toJson(), testBalance.toJson());
  });

  test('Rng da la misma secuencia con la misma semilla', () {
    final a = Rng(7), b = Rng(7);
    expect([for (var i = 0; i < 20; i++) a.nextInt(1000)], [for (var i = 0; i < 20; i++) b.nextInt(1000)]);
  });
}
