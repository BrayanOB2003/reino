import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  test('las órdenes se aplican en el siguiente tick, no antes', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.issue(const SetJobTarget(Job.woodcutter, 2));
    expect(realm.jobTargets[Job.woodcutter], 0);
    realm.tick();
    expect(realm.jobTargets[Job.woodcutter], 2);
    expect(realm.pawns.where((p) => p.job == Job.woodcutter), hasLength(2));
  });

  test('subir y bajar un oficio mueve peones desde y hacia los constructores', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.issue(const SetJobTarget(Job.miner, 3));
    realm.tick();
    expect(realm.summary().jobCounts[Job.miner], 3);
    expect(realm.summary().builders, 0);
    realm.issue(const SetJobTarget(Job.miner, 1));
    realm.tick();
    expect(realm.summary().jobCounts[Job.miner], 1);
    expect(realm.summary().builders, 2);
  });

  test('pedir más peones de los que hay asigna los que haya', () {
    final realm = Realm.newGame(balance: growthBalance, map: openMap());
    realm.issue(const SetJobTarget(Job.shepherd, 10));
    realm.tick();
    expect(realm.summary().jobCounts[Job.shepherd], 3);
    expect(realm.summary().jobTargets[Job.shepherd], 10);
  });

  test('quien lleva carga la entrega antes de cambiar de oficio', () {
    final realm = Realm(
      balance: testBalance,
      map: mapFrom([
        'C......',
        '.....T.',
      ]),
      jobs: {Job.woodcutter: 1},
    );
    // Trabaja hasta llevar carga y quitarle el oficio a mitad de camino de vuelta.
    while (realm.pawns.single.state != PawnState.carrying) {
      realm.tick();
    }
    realm.issue(const SetJobTarget(Job.woodcutter, 0));
    realm.advance(10);
    expect(realm.pawns.single.job, Job.none);
    expect(realm.stock[Resource.wood], 3);
  });
}
