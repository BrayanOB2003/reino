import '../core/cell.dart';
import '../core/realm.dart';
import '../population/pawn.dart';
import 'movement.dart';

/// Peones sin oficio: construyen. Van a un sitio libre junto a la obra más cercana,
/// trabajan con el martillo y, al terminarla, buscan otra.
void updateBuilder(Realm realm, Pawn pawn) {
  final dt = realm.balance.secondsPerTick;
  switch (pawn.state) {
    case PawnState.idle:
      if (pawn.carrying > 0) {
        goDeliver(realm, pawn);
        return;
      }
      _claimSite(realm, pawn);

    case PawnState.walkingToWork || PawnState.working when pawn.buildingId == null:
      pawn.state = PawnState.idle;

    case PawnState.walkingToWork:
      final site = realm.buildings[pawn.buildingId!];
      if (site.done) {
        leaveSite(realm, pawn);
        pawn.state = PawnState.idle;
        return;
      }
      if (followPath(pawn, realm.balance.pawnSpeed * dt)) {
        pawn.facingLeft = site.center.x < pawn.pos.x;
        pawn.state = PawnState.working;
      }

    case PawnState.working:
      final site = realm.buildings[pawn.buildingId!];
      if (!site.done) {
        site.progress += dt;
        if (site.progress >= realm.balance.buildings[site.kind]!.buildSeconds) realm.completeBuilding(site);
      }
      if (site.done) {
        leaveSite(realm, pawn);
        pawn.state = PawnState.idle;
      }

    case PawnState.carrying:
      updateCarrying(realm, pawn);
  }
}

/// Elige la obra pendiente más cercana con un sitio de trabajo libre al que se pueda llegar.
void _claimSite(Realm realm, Pawn pawn) {
  final sites = realm.buildings.where((b) => !b.done).toList()
    ..sort((a, b) => pawn.pos.distanceTo(a.center).compareTo(pawn.pos.distanceTo(b.center)));
  for (final site in sites) {
    final spots = site.workSpots.where((c) => realm.grid.isWalkableCell(c) && !site.builders.containsKey(c)).toList()
      ..sort((a, b) => pawn.pos.distanceTo(a.center).compareTo(pawn.pos.distanceTo(b.center)));
    for (final Cell spot in spots) {
      final path = realm.pathTo(pawn.pos, spot.center);
      if (path == null) continue;
      site.builders[spot] = pawn.id;
      pawn
        ..buildingId = site.id
        ..state = PawnState.walkingToWork;
      setPath(realm, pawn, path);
      return;
    }
  }
}

/// Suelta la obra en la que trabajaba (o hacia la que iba) el peón.
void leaveSite(Realm realm, Pawn pawn) {
  final id = pawn.buildingId;
  if (id != null) realm.buildings[id].release(pawn.id);
  pawn.buildingId = null;
}
