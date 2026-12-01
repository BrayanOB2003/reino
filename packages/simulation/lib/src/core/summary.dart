import '../jobs/job.dart';
import '../resources/resource.dart';

/// Resumen inmutable de la partida para la interfaz (barra de recursos, panel de oficios).
/// Se compara por valor, así la interfaz solo se redibuja cuando algo cambia.
class RealmSummary {
  const RealmSummary({
    required this.stock,
    required this.population,
    required this.populationCap,
    required this.jobCounts,
    required this.jobTargets,
    required this.sitesPending,
  });

  static const empty = RealmSummary(
    stock: {},
    population: 0,
    populationCap: 0,
    jobCounts: {},
    jobTargets: {},
    sitesPending: 0,
  );

  final Map<Resource, int> stock;
  final int population;
  final int populationCap;

  /// Peones que tienen cada oficio ahora mismo (incluye [Job.none]: constructores libres).
  final Map<Job, int> jobCounts;

  /// Cuántos quiere el jugador en cada oficio de recolección.
  final Map<Job, int> jobTargets;

  /// Obras sin terminar.
  final int sitesPending;

  int get builders => jobCounts[Job.none] ?? 0;

  @override
  bool operator ==(Object other) =>
      other is RealmSummary &&
      _mapEquals(other.stock, stock) &&
      other.population == population &&
      other.populationCap == populationCap &&
      _mapEquals(other.jobCounts, jobCounts) &&
      _mapEquals(other.jobTargets, jobTargets) &&
      other.sitesPending == sitesPending;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(stock.entries.map((e) => Object.hash(e.key, e.value))),
        population,
        populationCap,
        Object.hashAllUnordered(jobCounts.entries.map((e) => Object.hash(e.key, e.value))),
        Object.hashAllUnordered(jobTargets.entries.map((e) => Object.hash(e.key, e.value))),
        sitesPending,
      );
}

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) =>
    a.length == b.length && a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);
