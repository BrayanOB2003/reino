import '../core/realm.dart';
import '../jobs/job.dart';
import '../resources/resource.dart';

/// Nacimiento de peones en el castillo: uno cada [Balance.pawnSpawnSeconds] mientras haya
/// hueco de población y carne en el almacén (cada uno cuesta [Balance.pawnMeatCost]).
/// Si no queda ningún peón, nace uno gratis para que la partida nunca se atasque.
class Population {
  double _timer = 0;

  void update(Realm realm) {
    final balance = realm.balance;
    if (realm.pawns.isEmpty) {
      realm.addPawns(1, Job.none);
      _timer = 0;
      return;
    }
    final canGrow = realm.pawns.length < realm.populationCap && realm.stock[Resource.meat]! >= balance.pawnMeatCost;
    if (!canGrow) {
      _timer = 0;
      return;
    }
    _timer += balance.secondsPerTick;
    if (_timer >= balance.pawnSpawnSeconds) {
      _timer = 0;
      realm.stock[Resource.meat] = realm.stock[Resource.meat]! - balance.pawnMeatCost;
      realm.addPawns(1, Job.none);
    }
  }

  /// Fracción de la espera del próximo nacimiento (0–1), para la interfaz.
  double progress(Realm realm) => (_timer / realm.balance.pawnSpawnSeconds).clamp(0, 1);
}
