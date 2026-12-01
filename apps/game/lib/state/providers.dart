import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// El juego en marcha. Se inyecta con un override en el [ProviderScope] de la app.
final gameProvider = Provider<ReinoGame>((ref) => throw UnimplementedError('gameProvider sin override'));

/// Resumen de la partida para la interfaz. El juego lo actualiza en cada tick; los widgets
/// solo se redibujan cuando cambia algo (el resumen se compara por valor).
final summaryProvider = NotifierProvider<SummaryNotifier, RealmSummary>(SummaryNotifier.new);

class SummaryNotifier extends Notifier<RealmSummary> {
  @override
  RealmSummary build() => RealmSummary.empty;

  void publish(RealmSummary summary) {
    if (summary != state) state = summary;
  }
}

/// Modo construcción: qué edificio se está colocando (null = ninguno) y si el sitio
/// actual (bajo el centro de la pantalla) es válido.
final placementProvider = NotifierProvider<PlacementNotifier, PlacementState>(PlacementNotifier.new);

class PlacementState {
  const PlacementState({this.kind, this.check});

  final BuildingKind? kind;
  final Placement? check;

  bool get active => kind != null;

  @override
  bool operator ==(Object other) => other is PlacementState && other.kind == kind && other.check == check;

  @override
  int get hashCode => Object.hash(kind, check);
}

class PlacementNotifier extends Notifier<PlacementState> {
  @override
  PlacementState build() => const PlacementState();

  void start(BuildingKind kind) => state = PlacementState(kind: kind);

  void cancel() => state = const PlacementState();

  /// El juego informa de si el sitio actual es válido.
  void report(Placement? check) {
    if (state.kind != null && check != state.check) state = PlacementState(kind: state.kind, check: check);
  }
}
